import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';
import '../ad_service.dart';
import '../offline_cache_service.dart';

class ReaderScreen extends StatefulWidget {
  final String novelId;
  final String chapterId;
  final String novelTitle;
  const ReaderScreen({super.key, required this.novelId, required this.chapterId, required this.novelTitle});
  @override
  State<ReaderScreen> createState() => _ReaderScreenState();
}

class _ReaderScreenState extends State<ReaderScreen> {
  Map<String, dynamic>? chapter;
  bool isLoading = true;
  bool isDarkMode = false;
  double _fontSize = 18.0;
  Color _bgColor = Colors.white;
  Color _textColor = Colors.black;

  // TTS Variables
  final FlutterTts _flutterTts = FlutterTts();
  bool _isSpeaking = false;
  bool _isTtsReady = false;
  String _ttsStatusMessage = 'Mendeteksi mesin suara...';

  @override
  void initState() {
    super.initState();
    _initSettings();
    _loadChapter();
    _initSmartTts();
  }

  Future<void> _initSmartTts() async {
    try {
      // 1. Dapatkan daftar engine TTS yang tersedia (biasanya Google TTS)
      var engines = await _flutterTts.getEngines;
      if (engines.isNotEmpty) {
        // Gunakan Google TTS jika tersedia
        if (engines.contains("com.google.android.tts")) {
          await _flutterTts.setEngine("com.google.android.tts");
        }
      }

      // 2. Cek ketersediaan bahasa Indonesia
      var isAvailable = await _flutterTts.isLanguageAvailable("id-ID");
      
      if (isAvailable == true) {
        await _flutterTts.setLanguage("id-ID");
        _ttsStatusMessage = 'Siap membacakan.';
      } else {
        // Fallback jika bahasa Indonesia tidak ada
        await _flutterTts.setLanguage("en-US");
        _ttsStatusMessage = 'Bahasa Indonesia tidak ditemukan. Menggunakan bahasa default.';
        if (mounted) _showTtsDownloadDialog();
      }

      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      await _flutterTts.setPitch(1.0);

      _flutterTts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });

      _flutterTts.setErrorHandler((msg) {
        if (mounted) {
          setState(() => _isSpeaking = false);
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(content: Text('❌ Gagal memutar suara.'))
          );
        }
      });

      _isTtsReady = true;
      if (mounted) setState(() {});
    } catch (e) {
      debugPrint("TTS Init Error: $e");
      _ttsStatusMessage = 'Gagal inisialisasi TTS.';
    }
  }

  // Dialog Notifikasi untuk "Mengunduh" bahasa
  void _showTtsDownloadDialog() {
    showDialog(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => AlertDialog(
        title: const Row(
          children: [
            Icon(Icons.downloading, color: Color(0xFFE53935)),
            SizedBox(width: 8),
            Text('Unduh Suara'),
          ],
        ),
        content: const Text(
          'Mesin suara Bahasa Indonesia belum terinstal di perangkat Anda. '
          'Aplikasi akan mengarahkan Anda ke Pengaturan Suara HP untuk mengunduhnya. '
          'Setelah terunduh, fitur suara akan otomatis aktif.'
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            child: const Text('Nanti', style: TextStyle(color: Colors.grey)),
          ),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
            onPressed: () {
              Navigator.pop(ctx);
              ScaffoldMessenger.of(context).showSnackBar(
                const SnackBar(content: Text('Buka Pengaturan > Bahasa & Input > Output Teks-ke-Ucapan > Unduh Bahasa Indonesia.'))
              );
            },
            child: const Text('Mengerti', style: TextStyle(color: Colors.white)),
          )
        ],
      ),
    );
  }

  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('reader_dark_mode') ?? false;
    final size = prefs.getDouble('reader_font_size') ?? 18.0;
    
    if (mounted) {
      setState(() {
        isDarkMode = isDark;
        _fontSize = size;
        _bgColor = isDark ? const Color(0xFF121212) : Colors.white;
        _textColor = isDark ? Colors.white : Colors.black;
      });
    }
  }

  Future<void> _saveSettings() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('reader_dark_mode', isDarkMode);
    await prefs.setDouble('reader_font_size', _fontSize);
  }

  Future<void> _loadChapter() async {
    final cached = await OfflineCacheService.getChapter(widget.chapterId);
    if (cached != null && mounted) {
      setState(() { chapter = cached; isLoading = false; });
    }
    final data = await ApiService.get('/chapters/${widget.chapterId}');
    if (mounted && data['ok'] == true) {
      setState(() { chapter = data['chapter']; isLoading = false; });
    } else if (mounted && cached == null) {
      setState(() => isLoading = false);
    }
  }

  void _toggleTts() async {
    if (chapter == null || !_isTtsReady) return;

    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      String text = "${chapter!['title']}. ${chapter!['content']}";
      await _flutterTts.speak(text);
      setState(() => _isSpeaking = true);
    }
  }

  // === FITUR GIFT CREATOR (DIPULIHKAN) ===
  Future<void> _supportAuthor() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Dukung Penulis'),
        content: const Text('Kirim 5 Koin sebagai apresiasi untuk penulis?'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
            child: const Text('Kirim', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (confirm != true) return;

    final res = await ApiService.post('/user/support_author', {
      'novel_id': widget.novelId,
      'amount': 5,
    });

    if (!mounted) return;
    if (res['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('🩸 Darah persembahan diterima! 5 Koin mengalir ke sang Penulis.')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('💀 ${res['error']}')),
      );
    }
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      backgroundColor: _bgColor,
      builder: (_) => StatefulBuilder(
        builder: (context, setModalState) {
          return Padding(
            padding: const EdgeInsets.all(16),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('Pengaturan Baca', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold, color: _textColor)),
                const SizedBox(height: 16),
                Row(children: [
                  Text('Ukuran Font', style: TextStyle(color: _textColor)),
                  Expanded(child: Slider(
                    value: _fontSize, min: 14, max: 30,
                    onChanged: (v) {
                      setState(() => _fontSize = v);
                      setModalState(() {});
                      _saveSettings();
                    }
                  )),
                ]),
                SwitchListTile(
                  title: Text('Mode Malam', style: TextStyle(color: _textColor)),
                  value: isDarkMode,
                  activeColor: const Color(0xFFE53935),
                  onChanged: (v) {
                    setState(() {
                      isDarkMode = v;
                      _bgColor = v ? const Color(0xFF121212) : Colors.white;
                      _textColor = v ? Colors.white : Colors.black;
                    });
                    setModalState(() {});
                    _saveSettings();
                  },
                ),
              ],
            ),
          );
        }
      ),
    );
  }

  @override
  void dispose() {
    _flutterTts.stop();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFE53935))));
    if (chapter == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Gagal memuat chapter')));

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: Text(widget.novelTitle, style: TextStyle(color: _textColor, fontSize: 16)),
        backgroundColor: _bgColor,
        iconTheme: IconThemeData(color: _textColor),
        elevation: 0,
        actions: [
          // TOMBOL GIFT CREATOR
          IconButton(
            icon: const Icon(Icons.favorite, color: Colors.pink, size: 24),
            tooltip: 'Dukung Penulis (5 Coin)',
            onPressed: _supportAuthor,
          ),
          // TOMBOL TTS
          IconButton(
            icon: Icon(_isSpeaking ? Icons.stop_circle : Icons.play_circle_fill, 
              color: _isTtsReady ? const Color(0xFFE53935) : Colors.grey, size: 28),
            onPressed: _isTtsReady ? _toggleTts : null,
            tooltip: _isTtsReady ? 'Bacakan' : _ttsStatusMessage,
          ),
          // TOMBOL PENGATURAN
          IconButton(icon: Icon(Icons.settings, color: _textColor), onPressed: _showSettings),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(chapter!['title'] ?? '', style: TextStyle(fontSize: _fontSize + 4, fontWeight: FontWeight.bold, color: _textColor)),
            const SizedBox(height: 16),
            Text(chapter!['content'] ?? '', style: TextStyle(fontSize: _fontSize, height: 1.8, color: _textColor)),
            const SizedBox(height: 32),
          ],
        ),
      ),
    );
  }
}
