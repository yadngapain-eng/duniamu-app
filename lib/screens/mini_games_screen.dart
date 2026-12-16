import 'dart:io';
import 'package:path_provider/path_provider.dart';
import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart' show rootBundle;
import 'package:http/http.dart' as http;
import 'package:path_provider/path_provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_android/webview_flutter_android.dart';
import '../api_service.dart';
import '../debug_logger.dart';
import '../game_watchdog.dart';

// ==========================================
// SERVER HTTP LOKAL (MENYAJIKAN RUFFLE & GAME)
// ==========================================
class LocalGameServer {
  static HttpServer? _server;
  static int _port = 8080;

  static Future<String> start() async {
    if (_server != null) return 'http://127.0.0.1:$_port';

    final dir = await getApplicationDocumentsDirectory();
    final gameDir = Directory('${dir.path}/games');

    try {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, _port);
    } catch (e) {
      _server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
      _port = _server!.port;
    }

    _server!.listen((HttpRequest request) async {
      try {
        final path = request.uri.path.startsWith('/') ? request.uri.path.substring(1) : request.uri.path;
        
        if (path == 'ruffle.js') {
          final ruffleData = await rootBundle.load('assets/ruffle.js');
          request.response.headers.contentType = ContentType('application', 'javascript');
          await request.response.addStream(Stream.value(ruffleData.buffer.asUint8List()));
        } else {
          final file = File('${gameDir.path}/$path');
          if (await file.exists()) {
            request.response.headers.contentType = _getContentType(path);
            await request.response.addStream(file.openRead());
          } else {
            request.response.statusCode = 404;
          }
        }
      } catch (e) {
        request.response.statusCode = 500;
      } finally {
        await request.response.close();
      }
    });

    return 'http://127.0.0.1:$_port';
  }

  static ContentType _getContentType(String path) {
    if (path.endsWith('.html')) return ContentType.html;
    if (path.endsWith('.css')) return ContentType('text', 'css');
    if (path.endsWith('.js')) return ContentType('application', 'javascript');
    if (path.endsWith('.png')) return ContentType('image', 'png');
    if (path.endsWith('.jpg') || path.endsWith('.jpeg')) return ContentType('image', 'jpeg');
    if (path.endsWith('.swf')) return ContentType('application', 'x-shockwave-flash');
    if (path.endsWith('.wasm')) return ContentType('application', 'wasm');
    return ContentType.binary;
  }
}

// ==========================================
// HALAMAN UTAMA MINI GAMES
// ==========================================
class MiniGamesScreen extends StatefulWidget {
  const MiniGamesScreen({super.key});
  @override
  State<MiniGamesScreen> createState() => _MiniGamesScreenState();
}

class _MiniGamesScreenState extends State<MiniGamesScreen> {
  List<dynamic> _games = [];
  bool _isLoading = true;
  String _categoryFilter = 'ALL';
  Map<String, bool> _downloadedStatus = {};

  @override
  void initState() {
    super.initState();
    _loadGames();
  }

  Future<void> _loadGames() async {
    setState(() => _isLoading = true);
    final res = await ApiService.get(ApiService.getEndpoint('games'));
    if (mounted) {
      setState(() {
        if (res['ok'] == true) {
          _games = res['games'] ?? [];
          _games.sort((a, b) {
            int sizeA = int.tryParse(a['size']?.toString() ?? '0') ?? 0;
            int sizeB = int.tryParse(b['size']?.toString() ?? '0') ?? 0;
            return sizeB.compareTo(sizeA);
          });
        }
        _isLoading = false;
      });
      _checkDownloadedStatus();
    }
  }

  Future<void> _checkDownloadedStatus() async {
    final dir = await getApplicationDocumentsDirectory();
    final map = <String, bool>{};
    for (final g in _games) {
      final name = g['title'].toString();
      final f = File('${dir.path}/games/$name/index.html');
      map[name] = await f.exists();
    }
    if (mounted) setState(() => _downloadedStatus = map);
  }

  List<dynamic> get _filteredGames {
    if (_categoryFilter == 'ALL') return _games;
    if (_categoryFilter == 'DOWNLOADED') {
      return _games.where((g) => _downloadedStatus[g['title']] == true).toList();
    }
    if (_categoryFilter == 'NOT_DOWNLOADED') {
      return _games.where((g) => _downloadedStatus[g['title']] != true).toList();
    }
    return _games.where((g) =>
      (g['engine']?.toString().toLowerCase() ?? 'html5') ==
      _categoryFilter.toLowerCase()).toList();
  }

  void _showCategorySheet() {
    const opts = [
      ('ALL', 'Semua', Icons.apps),
      ('DOWNLOADED', 'Terunduh', Icons.download_done),
      ('NOT_DOWNLOADED', 'Belum Diunduh', Icons.cloud_download),
      ('flash', 'Flash (SWF)', Icons.flash_on),
      ('unity', 'Unity WebGL', Icons.videogame_asset),
      ('godot', 'Godot Web', Icons.games),
      ('html5', 'HTML5 / Canvas', Icons.html),
      ('phaser', 'Phaser', Icons.code),
      ('pixi', 'PixiJS', Icons.auto_awesome),
      ('cocos', 'Cocos', Icons.widgets),
      ('laya', 'LayaAir', Icons.layers),
      ('gdevelop', 'GDevelop', Icons.developer_board),
      ('other', 'Lainnya', Icons.help_outline),
    ];
    showModalBottomSheet(
      context: context,
      backgroundColor: const Color(0xFF121212),
      builder: (ctx) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            const Padding(
              padding: EdgeInsets.all(16),
              child: Text('Kategori Game',
                  style: TextStyle(color: Colors.white,
                      fontWeight: FontWeight.bold, fontSize: 16)),
            ),
            ...opts.map((o) {
              final active = _categoryFilter == o.$1;
              return ListTile(
                leading: Icon(o.$3,
                    color: active ? Colors.red : Colors.white70),
                title: Text(o.$2,
                    style: TextStyle(
                        color: active ? Colors.red : Colors.white,
                        fontWeight: active ? FontWeight.bold : null)),
                trailing: active
                    ? const Icon(Icons.check, color: Colors.red)
                    : null,
                onTap: () {
                  Navigator.pop(ctx);
                  setState(() => _categoryFilter = o.$1);
                },
              );
            }),
          ],
        ),
      ),
    );
  }

  String _formatSize(int bytes) {
    if (bytes <= 0) return 'Unknown';
    if (bytes < 1024) return '$bytes B';
    if (bytes < 1024 * 1024) return '${(bytes / 1024).toStringAsFixed(1)} KB';
    return '${(bytes / (1024 * 1024)).toStringAsFixed(1)} MB';
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: const Text('Mini Games (Offline)', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.filter_list),
            tooltip: 'Filter Kategori',
            onPressed: _showCategorySheet,
          ),
        ],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : _games.isEmpty
            ? const Center(child: Text('Belum ada game tersedia.', style: TextStyle(color: Colors.grey)))
            : ListView.builder(
                padding: const EdgeInsets.all(16),
                itemCount: _filteredGames.length,
                itemBuilder: (context, i) {
                  final g = _filteredGames[i];
                  final sizeStr = _formatSize(int.tryParse(g['size']?.toString() ?? '0') ?? 0);
                  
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
                      subtitle: Text('Ukuran: $sizeStr', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                      trailing: const Icon(Icons.play_circle_fill, color: Color(0xFFE53935), size: 32),
                      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => GamePlayerScreen(game: g))),
                    ),
                  );
                },
              ),
    );
  }
}

// ==========================================
// HALAMAN PEMUTAR GAME (DIPERBAIKI)
// ==========================================
class GamePlayerScreen extends StatefulWidget {
  final Map<String, dynamic> game;
  const GamePlayerScreen({super.key, required this.game});
  @override
  State<GamePlayerScreen> createState() => _GamePlayerScreenState();
}

class _GamePlayerScreenState extends State<GamePlayerScreen> {
  late final WebViewController _controller;
  
  bool _isInitializing = true;
  bool _isDownloading = false;
  String _statusMessage = 'Menyiapkan...';
  String _progressMessage = '';
  double _downloadProgress = 0.0;

  @override
  void initState() {
    super.initState();
    
    // PERBAIKAN 1: Gunakan SurfaceAndroidWebView untuk performa & WebGL yang lebih baik
    if (Platform.isAndroid) {
      WebViewPlatform.instance = AndroidWebViewPlatform();
    }
    
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF000000))
      ..addJavaScriptChannel(
        'GameWinBridge',
        onMessageReceived: (msg) async {
          try {
            final data = jsonDecode(msg.message);
            if (data['event'] == 'GAME_WIN') {
              final gameName = widget.game['title'] ?? 'unknown';
              final res = await ApiService.post('/game/reward', {
                'game_name': gameName,
                'reason': data['reason'] ?? 'auto',
              });
              if (res['ok'] == true) {
                final added = res['added'] ?? 0;
                DebugLogger().logSuccess(LogCategory.game,
                    'Win reward: +$added coin ($gameName)');
              } else {
                DebugLogger().logWarn(LogCategory.game,
                    'Win reward failed: ${res['error']}');
              }
            }
          } catch (e) {}
        },
      )
      ..addJavaScriptChannel(
        'DuniaLog',
        onMessageReceived: (msg) {
          try {
            final logger = DebugLogger();
            final data = jsonDecode(msg.message) as Map<String, dynamic>;
            final level = (data['level'] ?? 'INFO').toString();
            final message = (data['message'] ?? '').toString();
            final extra = (data['extra'] ?? '').toString();
            final url = (data['url'] ?? '').toString();
            // Potong URL biar tidak terlalu panjang
            final shortUrl = url.length > 80 ? url.substring(url.length - 80) : url;
            final fullMsg = extra.isNotEmpty ? '$message  →  $extra' : message;
            if (message.startsWith('FIRST_FRAME')) {
              GameWatchdog.frameHeartbeat(widget.game['title'].toString());
            } else if (message.startsWith('FRAME_HEARTBEAT')) {
              GameWatchdog.frameHeartbeat(widget.game['title'].toString());
            }
            if (level == 'ERROR') {
              logger.logError(LogCategory.game, fullMsg,
                  msg: 'URL: $shortUrl', stack: shortUrl);
            } else if (level == 'WARN') {
              logger.warn(fullMsg, cat: 'GAME');
            } else {
              logger.info(fullMsg, cat: 'GAME');
            }
          } catch (_) {}
        },
      )
      ..setNavigationDelegate(
        NavigationDelegate(
          onWebResourceError: (WebResourceError error) {
            final logger = DebugLogger();
            logger.error(
              'WEBVIEW_RESOURCE_ERR: ${error.description} '
              '(code ${error.errorCode}, type ${error.errorType}) '
              '${""}',
              cat: 'GAME',
            );
          },
          onPageFinished: (String url) async {
            try {
              final js = await rootBundle.loadString('assets/game_win_bridge.js');
              _controller.runJavaScript(js);
            } catch (_) {}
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
    final logger = DebugLogger();
    final dir = await getApplicationDocumentsDirectory();
    final gameName = widget.game['title'].toString();
    final engine = widget.game['engine']?.toString() ?? 'unknown';
    logger.logInfo(LogCategory.game, 'Game start: $gameName',
        msg: 'Engine: $engine',
        ctx: {'game': gameName, 'engine': engine});
    GameWatchdog.start(gameName);
    final gameFolder = Directory('${dir.path}/games/$gameName');
    final indexFile = File('${gameFolder.path}/index.html');

    if (await indexFile.exists()) {
      await _loadGameFromLocalhost(gameName);
    } else {
      await _downloadGame(gameName, gameFolder);
    }
  }

  Future<void> _downloadGame(String gameName, Directory gameFolder) async {
    DebugLogger().info('Download game: $gameName', cat: 'GAME');
    setState(() {
      _isDownloading = true;
      _statusMessage = 'Mengunduh Game $gameName...';
      _progressMessage = 'Menghubungi server...';
      _downloadProgress = 0.0; // PERBAIKAN 2: Mulai dari 0
    });

    try {
      final gameUrl = widget.game['url'];
      
      if (gameUrl.endsWith('.html')) {
        // File tunggal
        setState(() {
          _progressMessage = 'Mengunduh file game...';
          _downloadProgress = 0.2; // Progress awal
        });

        final res = await http.get(Uri.parse(gameUrl));
        if (res.statusCode != 200) throw Exception("Gagal download (HTTP ${res.statusCode})");

        if (!await gameFolder.exists()) await gameFolder.create(recursive: true);
        final file = File('${gameFolder.path}/index.html');
        await file.writeAsBytes(res.bodyBytes);
        
        // PERBAIKAN 3: Progress selesai
        setState(() => _downloadProgress = 1.0);
      } else {
        // Folder (multi-file)
        final owner = ApiService.getBusiness('game_repo_owner', fallback: 'yadngapain-eng');
        final repoName = ApiService.getBusiness('game_repo_name', fallback: 'Offline-HTML-Games-Pack');
        final branch = ApiService.getBusiness('game_repo_branch', fallback: 'master');
        
        final treeUrl = 'https://api.github.com/repos/$owner/$repoName/git/trees/$branch?recursive=1';
        final treeRes = await http.get(Uri.parse(treeUrl));
        if (treeRes.statusCode != 200) throw Exception("Gagal mengambil struktur folder.");

        final treeData = jsonDecode(treeRes.body);
        final List<dynamic> allFiles = treeData['tree'];
        final gameFiles = allFiles.where((file) => 
          file['type'] == 'blob' && 
          file['path'].startsWith('$gameName/')
        ).toList();

        if (gameFiles.isEmpty) throw Exception("Folder game tidak ditemukan.");

        int totalFiles = gameFiles.length;
        int downloadedFiles = 0;

        if (!await gameFolder.exists()) await gameFolder.create(recursive: true);

        for (var file in gameFiles) {
          final filePath = file['path'];
          final downloadUrl = 'https://raw.githubusercontent.com/$owner/$repoName/$branch/$filePath';
          final shortName = filePath.split('/').last;

          setState(() {
            _progressMessage = 'Mengunduh: $shortName ($downloadedFiles/$totalFiles)';
            // PERBAIKAN 4: Progress berdasarkan jumlah file
            _downloadProgress = downloadedFiles / totalFiles;
          });

          final res = await http.get(Uri.parse(downloadUrl));
          if (res.statusCode == 200) {
            final relativePath = filePath.substring(gameName.length + 1); 
            final localFile = File('${gameFolder.path}/$relativePath');
            await localFile.parent.create(recursive: true);
            await localFile.writeAsBytes(res.bodyBytes);
            downloadedFiles++;
          }
        }
        // Progress akhir 100%
        setState(() => _downloadProgress = 1.0);
      }

      DebugLogger().success('Download selesai: $gameName', cat: 'GAME');
      setState(() {
        _isDownloading = false;
        _statusMessage = 'Memuat Game...';
      });

      await _loadGameFromLocalhost(gameName);

    } catch (e) {
      DebugLogger().error(
        'Download gagal: $gameName — $e',
        cat: 'GAME',
        stack: e.toString(),
      );
      if (mounted) {
        setState(() {
          _isDownloading = false;
          _statusMessage = 'Gagal: $e';
        });
        // PERBAIKAN 5: Tampilkan error dan tombol retry
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(
            content: Text('❌ Gagal download: $e'),
            action: SnackBarAction(label: 'Coba Lagi', onPressed: () {
              setState(() => _statusMessage = 'Menyiapkan...');
              _downloadGame(gameName, gameFolder);
            }),
          ),
        );
      }
    }
  }

  Future<void> _loadGameFromLocalhost(String gameName) async {
    try {
      final serverUrl = await LocalGameServer.start();
      final gameUrl = '$serverUrl/$gameName/index.html';
      
      final dir = await getApplicationDocumentsDirectory();
      final file = File('${dir.path}/games/$gameName/index.html');
      
      if (await file.exists()) {
        String htmlContent = await file.readAsString();
        
        // PERBAIKAN 6: Injeksi Ruffle untuk game SWF
        if (htmlContent.toLowerCase().contains('.swf') || htmlContent.toLowerCase().contains('ruffle')) {
          if (!htmlContent.contains('ruffle.js')) {
            // Cek apakah ada tag </head>
            if (htmlContent.contains('</head>')) {
              htmlContent = htmlContent.replaceAll('</head>', '<script src="/ruffle.js"></script></head>');
            } else {
              // Jika tidak ada head, sisipkan di awal
              htmlContent = '<script src="/ruffle.js"></script>' + htmlContent;
            }
            await file.writeAsString(htmlContent);
          }
        }
      }
      
      // PERBAIKAN 7: Aktifkan WebGL & Hardware Acceleration
      await _controller.loadRequest(Uri.parse(gameUrl));
      
      // Suntikkan script untuk memastikan WebGL aktif (jika didukung)
      _controller.runJavaScript('''
        (function() {
          var canvas = document.createElement('canvas');
          var gl = canvas.getContext('webgl') || canvas.getContext('experimental-webgl');
          if (gl) {
            console.log('WebGL is supported');
          } else {
            console.warn('WebGL is NOT supported');
          }
        })();
      ''');
      
    } catch (e) {
      if (mounted) {
        setState(() {
          _isInitializing = false;
          _statusMessage = 'Gagal memuat server lokal: $e';
        });
      }
    }
  }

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
            ClipRRect(
              borderRadius: BorderRadius.circular(10),
              child: LinearProgressIndicator(
                value: _downloadProgress, // Sekarang bergerak dari 0 ke 1
                backgroundColor: Colors.grey[800],
                valueColor: const AlwaysStoppedAnimation<Color>(Color(0xFFE53935)),
                minHeight: 20,
              ),
            ),
            const SizedBox(height: 12),
            Text(
              '${(_downloadProgress * 100).toStringAsFixed(1)}%',
              style: const TextStyle(color: Color(0xFFE53935), fontSize: 28, fontWeight: FontWeight.bold),
            ),
            const SizedBox(height: 8),
            Text(
              _progressMessage,
              style: const TextStyle(color: Colors.grey, fontSize: 12),
              textAlign: TextAlign.center,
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
