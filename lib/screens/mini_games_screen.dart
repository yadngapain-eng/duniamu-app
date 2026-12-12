import 'dart:io';
import 'package:flutter/material.dart';
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:archive/archive_io.dart';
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
        title: const Text('Mini Games', style: TextStyle(fontWeight: FontWeight.bold)),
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
  bool _isLoading = true;
  bool _isDownloading = false;
  String _statusMessage = 'Menyiapkan game...';

  @override
  void initState() {
    super.initState();
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageFinished: (String url) {
            if (mounted) setState(() => _isLoading = false);
            // Paksa fokus ke canvas
            _controller.runJavaScript('''
              setTimeout(function() {
                var canvas = document.querySelector('canvas');
                if (canvas) { 
                  canvas.setAttribute('tabindex', '0');
                  canvas.focus(); 
                }
                window.focus();
              }, 1000);
            ''');
          },
        ),
      );
    _initGame();
  }

  // ==========================================
  // LOGIKA BARU: DOWNLOAD ZIP & EKSTRAK
  // ==========================================
  Future<void> _initGame() async {
    final dir = await getApplicationDocumentsDirectory();
    final gameDir = Directory('${dir.path}/games');
    
    // Cek folder game, jika belum ada buat
    if (!await gameDir.exists()) {
      await gameDir.create(recursive: true);
    }

    // Kita gunakan link ZIP dari GitHub
    // Format URL ZIP GitHub: https://github.com/user/repo/archive/refs/heads/branch.zip
    // Sesuaikan URL ZIP dengan repositori yang Anda gunakan
    final String repoZipUrl = "https://github.com/tw31122007/HTML-Games-V2/archive/refs/heads/main.zip";
    
    // Cek apakah repo sudah pernah diunduh
    final flagFile = File('${gameDir.path}/repo_downloaded.txt');
    if (!await flagFile.exists()) {
      // Jika belum, unduh dan ekstrak
      await _downloadAndExtractZip(repoZipUrl, gameDir, flagFile);
    } else {
      // Jika sudah, langsung buka game
      await _loadLocalGame(gameDir);
    }
  }

  Future<void> _downloadAndExtractZip(String url, Directory gameDir, File flagFile) async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Mengunduh seluruh game (hanya sekali)...';
    });

    try {
      final res = await http.get(Uri.parse(url));
      if (res.statusCode == 200) {
        final zipPath = '${gameDir.path}/games.zip';
        final zipFile = File(zipPath);
        await zipFile.writeAsBytes(res.bodyBytes);

        setState(() => _statusMessage = 'Mengekstrak file game...');
        
        // Ekstrak file ZIP
        final bytes = await zipFile.readAsBytes();
        final archive = ZipDecoder().decodeBytes(bytes);
        
        for (final file in archive) {
          final filename = file.name;
          if (file.isFile) {
            final data = file.content as List<int>;
            final outFile = File('${gameDir.path}/$filename');
            await outFile.create(recursive: true);
            await outFile.writeAsBytes(data);
          } else {
            await Directory('${gameDir.path}/$filename').create(recursive: true);
          }
        }
        
        // Hapus file ZIP setelah ekstrak
        await zipFile.delete();
        // Buat file penanda bahwa unduhan sukses
        await flagFile.writeAsString('OK');

        setState(() {
          _isDownloading = false;
          _statusMessage = 'Memuat game...';
        });
        
        await _loadLocalGame(gameDir);
      } else {
        throw Exception("Gagal mengunduh ZIP (Status: ${res.statusCode})");
      }
    } catch (e) {
      setState(() {
        _isDownloading = false;
        _statusMessage = 'Gagal mengunduh: $e';
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Gagal download: $e')));
      }
    }
  }

  Future<void> _loadLocalGame(Directory gameDir) async {
    // Path folder dari ZIP biasanya: HTML-Games-V2-main/nama-game/index.html
    // Sesuaikan path sesuai struktur folder GitHub
    final gameFolderName = widget.game['title'].toString().toLowerCase().replaceAll(' ', '-');
    final localPath = '${gameDir.path}/HTML-Games-V2-main/$gameFolderName/index.html';
    
    final file = File(localPath);
    if (await file.exists()) {
      await _controller.loadFile(localPath);
      if (mounted) setState(() => _isLoading = false);
    } else {
      if (mounted) {
        setState(() {
          _isLoading = false;
          _statusMessage = 'Folder game tidak ditemukan. Periksa kembali nama folder.';
        });
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.game['title'] ?? 'Game'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
      ),
      body: _isLoading || _isDownloading
          ? Center(
              child: Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  const CircularProgressIndicator(color: Color(0xFFE53935)),
                  const SizedBox(height: 20),
                  Text(_statusMessage, style: const TextStyle(color: Colors.white70)),
                ],
              ),
            )
          : WebViewWidget(controller: _controller),
    );
  }
}
