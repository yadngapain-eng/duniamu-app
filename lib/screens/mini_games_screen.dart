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
            // Auto-focus canvas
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
    final folderName = widget.game['title'].toString();
    final gameFolder = Directory('${dir.path}/games/$folderName');
    final indexFile = File('${gameFolder.path}/index.html');

    if (await indexFile.exists()) {
      // Game sudah ada di HP
      await _loadLocalGame(indexFile.path);
    } else {
      // Game belum ada, download khusus game ini
      await _downloadSpecificGame(folderName, gameFolder);
    }
  }

  // ==========================================
  // FUNGSI DOWNLOAD PER GAME (GitHub API)
  // ==========================================
  Future<void> _downloadSpecificGame(String folderName, Directory gameFolder) async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Mengunduh Game...';
      _progressMessage = 'Menghubungi server...';
    });

    try {
      // Ambil daftar file di folder game tersebut
      final apiUrl = 'https://api.github.com/repos/tw31122007/HTML-Games-V2/contents/$folderName';
      final res = await http.get(Uri.parse(apiUrl));

      if (res.statusCode != 200) {
        throw Exception("Folder game tidak ditemukan di server.");
      }

      final List<dynamic> files = jsonDecode(res.body);
      
      // Hitung total file (termasuk subfolder jika ada)
      int totalFiles = files.where((f) => f['type'] == 'file').length;
      int downloadedFiles = 0;

      if (totalFiles == 0) throw Exception("Game tidak memiliki file.");

      if (!await gameFolder.exists()) await gameFolder.create(recursive: true);

      // Loop dan unduh setiap file
      for (var fileData in files) {
        if (fileData['type'] == 'file') {
          final downloadUrl = fileData['download_url'];
          final fileName = fileData['name'];
          
          setState(() {
            _progressMessage = 'Mengunduh $fileName ($downloadedFiles/$totalFiles)';
          });

          final fileRes = await http.get(Uri.parse(downloadUrl));
          if (fileRes.statusCode == 200) {
            final file = File('${gameFolder.path}/$fileName');
            await file.writeAsBytes(fileRes.bodyBytes);
            downloadedFiles++;
          }
        }
      }

      setState(() {
        _isDownloading = false;
        _statusMessage = 'Memuat Game...';
      });

      // Buka game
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
              _downloadSpecificGame(folderName, gameFolder);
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
  // UI DOWNLOAD YANG JELAS (TIDAK STUCK)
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

          // Progress Bar: Hanya muncul jika sedang download
          if (_isDownloading) ...[
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              // Gunakan Indeterminate Progress Bar (animasi berjalan) 
              // karena kita tidak tahu total ukuran byte, hanya jumlah file
              child: const LinearProgressIndicator(
                backgroundColor: Colors.grey,
                valueColor: AlwaysStoppedAnimation<Color>(Color(0xFFE53935)),
                minHeight: 20,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              _progressMessage,
              style: const TextStyle(color: Colors.grey, fontSize: 14, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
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
