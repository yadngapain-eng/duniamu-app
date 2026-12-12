import 'dart:io';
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
  bool _isOffline = false;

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
          },
        ),
      );
    _loadGame();
  }

  Future<void> _loadGame() async {
    final gameId = widget.game['id'];
    final dir = await getApplicationDocumentsDirectory();
    final file = File('${dir.path}/game_$gameId.html');

    if (await file.exists()) {
      // Jika sudah didownload, muat dari file lokal (Offline)
      final html = await file.readAsString();
      _controller.loadHtmlString(html);
      if (mounted) setState(() => _isOffline = true);
    } else {
      // Jika belum, muat dari internet
      _controller.loadRequest(Uri.parse(widget.game['url']));
      if (mounted) setState(() => _isOffline = false);
    }
  }

  Future<void> _downloadGame() async {
    setState(() => _isDownloading = true);
    try {
      final res = await http.get(Uri.parse(widget.game['url']));
      if (res.statusCode == 200) {
        final dir = await getApplicationDocumentsDirectory();
        final file = File('${dir.path}/game_${widget.game['id']}.html');
        await file.writeAsString(res.body);
        
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('✅ Game berhasil diunduh! Bisa dimainkan offline.')));
          setState(() => _isOffline = true);
          _controller.loadHtmlString(res.body);
        }
      } else {
        throw Exception("Gagal mengunduh file game");
      }
    } catch (e) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('❌ Gagal download: $e')));
      }
    } finally {
      if (mounted) setState(() => _isDownloading = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(widget.game['title'] ?? 'Game'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        actions: [
          if (_isOffline)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(child: Text('📴 Offline', style: TextStyle(color: Colors.green, fontSize: 12))),
            )
          else
            IconButton(
              icon: _isDownloading 
                ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                : const Icon(Icons.download),
              tooltip: 'Download untuk Offline',
              onPressed: _isDownloading ? null : _downloadGame,
            )
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : WebViewWidget(controller: _controller),
    );
  }
}
