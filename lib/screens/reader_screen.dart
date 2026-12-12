import 'dart:typed_data';
import 'package:flutter/material.dart';
import 'package:flutter_tts/flutter_tts.dart';
import 'package:flowery_tts/flowery_tts.dart';
import 'package:just_audio/just_audio.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';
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

  // --- FALLBACK TTS VARIABLES ---
  final AudioPlayer _audioPlayer = AudioPlayer();
  final FlutterTts _flutterTts = FlutterTts();
  final FloweryTts _flowery = FloweryTts();
  bool _isSpeaking = false;
  bool _isLoadingAudio = false;
  bool _isSystemTtsReady = false;

  @override
  void initState() {
    super.initState();
    _initSettings();
    _loadChapter();
    _setupAudioPlayer();
    _initSystemTts();
  }

  void _setupAudioPlayer() {
    _audioPlayer.playerStateStream.listen((state) {
      if (state.processingState == ProcessingState.completed && mounted) {
        setState(() => _isSpeaking = false);
      }
    });
  }

  Future<void> _initSystemTts() async {
    try {
      await _flutterTts.setLanguage("id-ID");
      await _flutterTts.setSpeechRate(0.45);
      await _flutterTts.setVolume(1.0);
      _flutterTts.setCompletionHandler(() {
        if (mounted) setState(() => _isSpeaking = false);
      });
      _isSystemTtsReady = true;
    } catch (e) {
      debugPrint("System TTS Init Error: $e");
    }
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

  // --- LOGIKA FALLBACK TTS ---
  void _toggleTts() async {
    if (chapter == null) return;

    if (_isSpeaking) {
      await _audioPlayer.stop();
      await _flutterTts.stop();
      setState(() => _isSpeaking = false);
      return;
    }

    setState(() => _isLoadingAudio = true);
    String text = "${chapter!['title']}. ${chapter!['content']}";
    if (text.length > 3000) text = text.substring(0, 3000) + "...";

    // 1. Coba Flowery TTS (Online)
    try {
      final audioBytes = await _flowery.tts(text: text, voice: 'id-ID-Standard-A');
      if (audioBytes != null && audioBytes.isNotEmpty) {
        await _audioPlayer.setAudioSource(
          Uint8ListAudioSource(audioBytes, contentType: 'audio/mpeg'),
        );
        await _audioPlayer.play();
        setState(() { _isSpeaking = true; _isLoadingAudio = false; });
        return; // Berhasil, keluar dari fungsi
      }
    } catch (e) {
      debugPrint("Flowery TTS Gagal: $e. Beralih ke TTS Sistem.");
    }

    // 2. Fallback ke Flutter TTS (Sistem)
    if (_isSystemTtsReady) {
      try {
        await _flutterTts.speak(text);
        setState(() { _isSpeaking = true; _isLoadingAudio = false; });
        return; // Berhasil
      } catch (e) {
        debugPrint("System TTS Gagal: $e");
      }
    }

    // 3. Jika semua gagal
    setState(() => _isLoadingAudio = false);
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('❌ Gagal memuat suara. Periksa koneksi internet atau pengaturan TTS di HP Anda.')),
      );
    }
  }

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
    final res = await ApiService.post('/user/support_author', {'novel_id': widget.novelId, 'amount': 5});
    if (!mounted) return;
    if (res['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Darah persembahan diterima!')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 ${res['error']}')));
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
    _audioPlayer.dispose();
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
          IconButton(icon: const Icon(Icons.favorite, color: Colors.pink, size: 24), onPressed: _supportAuthor),
          IconButton(
            icon: _isLoadingAudio 
              ? const SizedBox(width: 24, height: 24, child: CircularProgressIndicator(color: Color(0xFFE53935), strokeWidth: 2))
              : Icon(_isSpeaking ? Icons.stop_circle : Icons.play_circle_fill, color: const Color(0xFFE53935), size: 28),
            onPressed: _isLoadingAudio ? null : _toggleTts,
          ),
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
