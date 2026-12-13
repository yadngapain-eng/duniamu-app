import 'dart:io';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import '../api_service.dart';

class MiniGamesScreen extends StatefulWidget {
  const MiniGamesScreen({super.key});
  @override
  State<MiniGamesScreen> createState() => _MiniGamesScreenState();
}

class _MiniGamesScreenState extends State<MiniGamesScreen> {
  List<dynamic> _games = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  Future<void> _loadGames() async {
    setState(() => _isLoading = true);
    final res = await ApiService.get('/games');
    if (mounted) {
      setState(() {
        if (res['ok'] == true) _games = res['games'] ?? [];
        _isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: const Text('Mini Games (Offline)', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : _games.isEmpty
            ? const Center(child: Text('Belum ada game tersedia.', style: TextStyle(color: Colors.grey)))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _games.length,
                itemBuilder: (context, i) {
                  final g = _games[i];
                  return Card(
                    color: const Color(0xFF1A1A1A),
                    margin: const EdgeInsets.only(bottom: 16),
                    shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF333333))),
                    child: ListTile(
                      contentPadding: const EdgeInsets.all(12),
                      leading: ClipRRect(
                        borderRadius: BorderRadius.circular(8),
                        child: Image.network(g['cover'] ?? '', width: 60, height: 60, fit: BoxFit.cover, errorBuilder: (_,__,___) => Container(width: 60, height: 60, color: Colors.grey[800], child: const Icon(Icons.gamepad, color: Colors.grey))),
                      ),
                      title: Text(g['title'] ?? 'Game', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                      trailing: const Icon(Icons.play_circle_fill, color: Color(0xFFE53935), size: 32),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GamePlayerScreen(game: g))),
                    ),
                  );
                },
              ),
    );
  }
}

class GamePlayerScreen extends StatefulWidget {
  final Map<String, dynamic> game;
  const GamePlayerScreen({super.key, required this.game});
  @override
  State<GamePlayerScreen> createState() => _GamePlayerScreenState();
}

class _GamePlayerScreenState extends State<GamePlayerScreen> {
  late final WebViewController _controller;
  
  // State UI
  bool _isInitializing = true;
  bool _isDownloading = false;
  String _statusMessage = 'Menyiapkan...';
  String _progressMessage = '';
  double _downloadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) setState(() => _isInitializing = false);
            // Auto-focus canvas untuk game HTML5 / Ruffle
            _controller.runJavaScript('''
              setTimeout(function() {
                var canvas = document.querySelector('canvas');
                if (canvas) { canvas.setAttribute('tabindex', '0'); canvas.focus(); }
                window.focus();
              }, 1000);
            ''');
          },
        ),
      );
    _initGame();
  }

  Future<void> _initGame() async {
    final dir = await getApplicationDocumentsDirectory();
    final folderName = widget.game['title'].toString(); // Nama folder PERSIS dari DB
    final gameFolder = Directory('${dir.path}/games/$folderName');
    final indexFile = File('${gameFolder.path}/index.html');

    if (await indexFile.exists()) {
      // Game sudah ada di HP
      await _loadLocalGame(indexFile.path);
    } else {
      // Game belum ada, unduh khusus game ini
      await _downloadGameRecursively(folderName, gameFolder);
    }
  }

  // ==========================================
  // FUNGSI DOWNLOAD REKURSIF (HANYA GAME YANG DIKLIK)
  // ==========================================
  Future<void> _downloadGameRecursively(String folderName, Directory gameFolder) async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Mengunduh Game $folderName...';
      _progressMessage = 'Menghubungi server...';
    });

    try {
      // 1. Ambil struktur folder dari GitHub API
      final treeUrl = 'https://api.github.com/repos/tw31122007/HTML-Games-V2/git/trees/main?recursive=1';
      final treeRes = await http.get(Uri.parse(treeUrl));
      
      if (treeRes.statusCode != 200) throw Exception("Gagal mengambil struktur folder (HTTP ${treeRes.statusCode})");

      final treeData = jsonDecode(treeRes.body);
      final List<dynamic> allFiles = treeData['tree'];
      
      // 2. Filter hanya file yang berada di dalam folder game yang dipilih
      final gameFiles = allFiles.where((file) => 
        file['type'] == 'blob' && 
        file['path'].startsWith('$folderName/')
      ).toList();

      if (gameFiles.isEmpty) throw Exception("Folder game tidak ditemukan di server.");

      int totalFiles = gameFiles.length;
      int downloadedFiles = 0;

      if (!await gameFolder.exists()) await gameFolder.create(recursive: true);

      // 3. Loop dan unduh setiap file
      for (var file in gameFiles) {
        final filePath = file['path']; // cth: 1v1lol/assets/image.png
        final downloadUrl = 'https://raw.githubusercontent.com/tw31122007/HTML-Games-V2/main/$filePath';
        
        // Buat nama file yang lebih pendek untuk UI
        final shortName = filePath.split('/').last;

        setState(() {
          _progressMessage = 'Mengunduh: $shortName ($downloadedFiles/$totalFiles)';
          _downloadProgress = downloadedFiles / totalFiles;
        });

        final res = await http.get(Uri.parse(downloadUrl));
        if (res.statusCode == 200) {
          // Tentukan path lokal relatif terhadap gameFolder
          // cth: '1v1lol/assets/image.png' -> 'assets/image.png'
          final relativePath = filePath.substring(folderName.length + 1); 
          final localFile = File('${gameFolder.path}/$relativePath');
          
          // Buat direktori induk jika belum ada
          await localFile.parent.create(recursive: true);
          await localFile.writeAsBytes(res.bodyBytes);
          downloadedFiles++;
        }
      }

      setState(() {
        _isDownloading = false;
        _statusMessage = 'Memuat Game...';
      });

      // 4. Muat game
      await _loadLocalGame('${gameFolder.path}/index.html');

    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _statusMessage = 'Gagal: $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal download: $e'),
            action: SnackBarAction(label: 'Coba Lagi', onPressed: () {
              setState(() => _statusMessage = 'Menyiapkan...');
              _downloadGameRecursively(folderName, gameFolder);
            }),
          ),
        );
      }
    }
  }

  Future<void> _loadLocalGame(String filePath) async {
    final file = File(filePath);
    if (await file.exists()) {
      await _controller.loadFile(filePath);
    } else {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _statusMessage = 'File index.html tidak ditemukan.';
        });
      }
    }
  }

  // ==========================================
  // UI PROGRESS YANG JELAS & KEREN
  // ==========================================
  Widget _buildLoadingUI() {
    return Container(
      color: const Color(0xFF0F0F0F),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(
            _isDownloading ? Icons.cloud_download : Icons.sports_esports,
            size: 80,
            color: const Color(0xFFE53935),
          ),
          const SizedBox(height: 24),
          
          Text(
            _statusMessage,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          if (_isDownloading) ...[
            // Progress Bar
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _downloadProgress,
                backgroundColor: Colors.grey[800],
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE53935)),
                minHeight: 20,
              ),
            ),
            const SizedBox(height: 12),
            // Persentase
            Text(
              '${(_downloadProgress * 100).toStringAsFixed(1)}%',
              style: const TextStyle(color: Color(0xFFE53935), fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            // Nama file yang sedang diunduh
            Text(
              _progressMessage,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 16),
            const Text(
              'Hanya mengunduh game ini, hemat kuota!',
              style: TextStyle(color: Colors.green, fontSize: 12),
            ),
          ],
        ],
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.game['title'] ?? 'Game'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
      ),
      body: _isInitializing || _isDownloading
          ? _buildLoadingUI()
          : WebViewWidget(controller: _controller),
    );
  }
}
