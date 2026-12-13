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
  
  // State untuk Progress
  bool _isInitializing = true;
  bool _isDownloading = false;
  bool _isExtracting = false;
  double _downloadProgress = 0.0;
  String _statusMessage = 'Menyiapkan...';
  String _speedMessage = '';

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
            // Paksa fokus ke canvas untuk Ruffle/Game HTML5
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
    final gameDir = Directory('${dir.path}/games');
    final extractedFolder = Directory('${gameDir.path}/HTML-Games-V2-main');
    
    // Pastikan folder utama ada
    if (!await gameDir.exists()) await gameDir.create(recursive: true);

    // Cek apakah file ZIP atau folder hasil ekstrak sudah ada
    if (await extractedFolder.exists()) {
      // Folder sudah ada, langsung load game
      await _loadLocalGame(gameDir);
    } else {
      // Belum ada, paksa unduh ZIP
      await _downloadAndExtractZip(gameDir);
    }
  }

  Future<void> _downloadAndExtractZip(Directory gameDir) async {
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Mengunduh Paket Game...';
    });

    final String repoZipUrl = "https://github.com/tw31122007/HTML-Games-V2/archive/refs/heads/main.zip";
    final zipPath = '${gameDir.path}/games.zip';
    final zipFile = File(zipPath);

    try {
      final client = http.Client();
      final request = http.Request('GET', Uri.parse(repoZipUrl));
      final response = await client.send(request);

      if (response.statusCode != 200) throw Exception("Server merespons: ${response.statusCode}");

      final contentLength = response.contentLength ?? 0;
      int receivedBytes = 0;
      final startTime = DateTime.now();

      final sink = zipFile.openWrite();

      // Stream download untuk progress bar
      await for (final chunk in response.stream) {
        sink.add(chunk);
        receivedBytes += chunk.length;
        
        // Hitung progress & kecepatan
        final elapsed = DateTime.now().difference(startTime).inSeconds;
        final speedMBps = elapsed > 0 ? (receivedBytes / 1024 / 1024) / elapsed : 0.0;

        if (contentLength > 0 && mounted) {
          setState(() {
            _downloadProgress = receivedBytes / contentLength;
            _speedMessage = '${(receivedBytes / 1024 / 1024).toStringAsFixed(1)} MB / ${(contentLength / 1024 / 1024).toStringAsFixed(1)} MB (${speedMBps.toStringAsFixed(1)} MB/s)';
          });
        }
      }
      await sink.close();
      client.close();

      // Mulai ekstraksi
      setState(() {
        _isDownloading = false;
        _isExtracting = true;
        _statusMessage = 'Mengekstrak 330+ Game...';
      });

      // Beri jeda UI sebentar sebelum proses berat
      await Future.delayed(const Duration(milliseconds: 500));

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

      // Hapus ZIP setelah ekstrak selesai
      await zipFile.delete();

      setState(() {
        _isExtracting = false;
        _statusMessage = 'Memuat Game...';
      });
      
      await _loadLocalGame(gameDir);

    } catch (e) {
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _isExtracting = false;
          _statusMessage = 'Gagal: $e';
        });
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal download: $e'),
            action: SnackBarAction(label: 'Coba Lagi', onPressed: () {
              setState(() => _statusMessage = 'Menyiapkan...');
              _downloadAndExtractZip(gameDir);
            }),
          ),
        );
      }
    }
  }

  Future<void> _loadLocalGame(Directory gameDir) async {
    // Ambil nama folder PERSIS dari database (harus sama dengan GitHub)
    final gameFolderName = widget.game['title'].toString();
    final localPath = '${gameDir.path}/HTML-Games-V2-main/$gameFolderName/index.html';
    
    final file = File(localPath);
    if (await file.exists()) {
      await _controller.loadFile(localPath);
    } else {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _statusMessage = 'Folder game "$gameFolderName" tidak ditemukan di dalam paket.';
        });
      }
    }
  }

  // ==========================================
  // UI PROGRESS BAR YANG KEREN
  // ==========================================
  Widget _buildLoadingUI() {
    return Container(
      color: const Color(0xFF0F0F0F),
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // Ikon Animasi
          Icon(
            _isDownloading ? Icons.cloud_download : (_isExtracting ? Icons.folder_zip : Icons.sports_esports),
            size: 80,
            color: const Color(0xFFE53935),
          ),
          const SizedBox(height: 24),
          
          // Teks Status
          Text(
            _statusMessage,
            style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
            textAlign: TextAlign.center,
          ),
          const SizedBox(height: 16),

          // Progress Bar (Hanya muncul saat download)
          if (_isDownloading) ...[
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
            Text(
              '${(_downloadProgress * 100).toStringAsFixed(1)}%',
              style: const TextStyle(color: Color(0xFFE53935), fontSize: 24, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _speedMessage,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
            ),
          ] else if (_isExtracting) ...[
             const CircularProgressIndicator(color: Colors.white70),
             const SizedBox(height: 16),
             const Text('Jangan tutup aplikasi...', style: TextStyle(color: Colors.grey, fontStyle: FontStyle.italic)),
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
      // Jika masih inisialisasi/download/ekstrak, tampilkan UI Progress
      body: _isInitializing || _isDownloading || _isExtracting
          ? _buildLoadingUI()
          : WebViewWidget(controller: _controller),
    );
  }
}
