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

  @override
  void initState() {
    super.initState();
    _initSettings();
    _loadChapter();
    _initTts();
  }

  void _initTts() {
    _flutterTts.setLanguage("id-ID");
    _flutterTts.setSpeechRate(0.5);
    _flutterTts.setCompletionHandler(() {
      if (mounted) setState(() => _isSpeaking = false);
    });
  }

  Future<void> _initSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final isDark = prefs.getBool('dark_mode') ?? false;
    if (mounted) {
      setState(() {
        isDarkMode = isDark;
        _bgColor = isDark ? const Color(0xFF121212) : Colors.white;
        _textColor = isDark ? Colors.white : Colors.black;
      });
    }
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
    if (chapter == null) return;
    if (_isSpeaking) {
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
    } else {
      String text = "${chapter!['title']}. ${chapter!['content']}";
      await _flutterTts.speak(text);
      setState(() => _isSpeaking = true);
    }
  }

  void _showSettings() {
    showModalBottomSheet(
      context: context,
      builder: (_) => Container(
        padding: const EdgeInsets.all(16),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Pengaturan Baca', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            Row(children: [
              const Text('Ukuran Font'),
              Expanded(child: Slider(value: _fontSize, min: 14, max: 26, onChanged: (v) => setState(() => _fontSize = v))),
            ]),
            const SizedBox(height: 8),
            const Text('Warna Latar'),
            const SizedBox(height: 8),
            Row(children: [
              _colorBtn(Colors.white, Colors.black),
              _colorBtn(const Color(0xFFF5E6D3), Colors.black87),
              _colorBtn(const Color(0xFF1E1E1E), Colors.white),
            ]),
          ],
        ),
      ),
    );
  }

  Widget _colorBtn(Color bg, Color text) {
    return GestureDetector(
      onTap: () => setState(() { _bgColor = bg; _textColor = text; isDarkMode = bg == const Color(0xFF1E1E1E); }),
      child: Container(margin: const EdgeInsets.only(right: 12), width: 40, height: 40, decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: Colors.grey))),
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
        actions: [
          IconButton(icon: Icon(_isSpeaking ? Icons.stop_circle : Icons.play_circle_fill, color: Color(0xFFE53935)), tooltip: 'Bacakan (TTS)', onPressed: _toggleTts),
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
