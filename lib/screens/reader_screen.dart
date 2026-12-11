import 'package:flutter/material.dart';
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
  List<dynamic> chapters = []; // Daftar semua chapter di novel ini
  int currentIndex = 0;
  
  bool isLoading = true;
  bool isLoadingChapters = true;
  bool isOffline = false;
  bool isCached = false;
  bool isDarkMode = false;
  
  double _fontSize = 18.0;
  Color _bgColor = const Color(0xFFFFFFFF);
  Color _textColor = Colors.black;

  @override
  void initState() {
    super.initState();
    _initSettings();
    _loadChapterList();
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

  Future<void> _loadChapterList() async {
    // 1. Ambil daftar chapter dari API
    try {
      final data = await ApiService.get('/novels/${widget.novelId}');
      if (data['ok'] == true && data['chapters'] != null) {
        chapters = data['chapters'];
        // Cari index berdasarkan chapterId yang dikirim
        currentIndex = chapters.indexWhere((c) => c['id'] == widget.chapterId);
        if (currentIndex == -1) currentIndex = 0; // Fallback
      }
    } catch (e) {
      print('Gagal load list chapter: $e');
    }

    if (mounted) setState(() => isLoadingChapters = false);
    _loadChapterContent(widget.chapterId);
  }

  Future<void> _loadChapterContent(String chapterId) async {
    setState(() => isLoading = true);

    // 1. Load dari cache dulu
    final cached = await OfflineCacheService.getChapter(chapterId);
    if (cached != null && mounted) {
      setState(() {
        chapter = cached;
        isOffline = true;
        isLoading = false;
      });
    }

    // 2. Load dari API
    try {
      final data = await ApiService.get('/chapters/$chapterId');
      if (!mounted) return;
      if (data['ok'] == true && data['chapter'] != null) {
        setState(() {
          chapter = data['chapter'];
          isOffline = false;
          isLoading = false;
        });
        // Simpan cache
        await OfflineCacheService.saveChapter(
          chapterId: chapterId,
          novelId: widget.novelId,
          title: data['chapter']['title'] ?? '',
          content: data['chapter']['content'] ?? '',
        );
        _checkCached(chapterId);
      } else if (cached == null && mounted) {
        setState(() { isLoading = false; });
      }
    } catch (e) {
      if (mounted && cached == null) {
        setState(() { isLoading = false; isOffline = true; });
      }
    }
    _saveToHistory(chapterId);
  }

  Future<void> _checkCached(String chapterId) async {
    final cached = await OfflineCacheService.isChapterCached(chapterId);
    if (mounted) setState(() => isCached = cached);
  }

  Future<void> _saveToHistory(String chapterId) async {
    await ApiService.post('/history', {'novel_id': widget.novelId, 'chapter_id': chapterId});
  }

  Future<void> _downloadChapter() async {
    final ch = chapter;
    if (ch == null) return;
    await OfflineCacheService.saveChapter(
      chapterId: ch['id'],
      novelId: widget.novelId,
      title: ch['title'] ?? '',
      content: ch['content'] ?? '',
    );
    await _checkCached(ch['id']);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('⚰️ Bab tersimpan di alam baka (offline, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)).')),
    );
  }

  void _toggleDarkMode() async {
    final newVal = !isDarkMode;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('dark_mode', newVal);
    if (mounted) {
      setState(() {
        isDarkMode = newVal;
        _bgColor = isDarkMode ? const Color(0xFF121212) : Colors.white;
        _textColor = isDarkMode ? Colors.white : Colors.black;
      });
    }
  }

  // === PINDAH CHAPTER + IKLAN ===
  void _changeChapter(int newIndex) {
    if (newIndex < 0 || newIndex >= chapters.length) return;

    // Tampilkan Iklan Interstitial dulu
    AdService.showInterstitialAd(
      onFinished: () {
        // Setelah iklan selesai/gagal/skip, load chapter baru
        if (!mounted) return;
        setState(() {
          currentIndex = newIndex;
          chapter = null; // Reset tampilan
        });
        _loadChapterContent(chapters[newIndex]['id']);
        // Scroll ke atas
      },
    );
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
  Future<void> _supportAuthor() async {
    final res = await ApiService.post('/user/support_author', {
      'novel_id': widget.novelId,
      'amount': 5, // Biaya 5 coin
    });
    
    if (mounted) {
      if (res['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('🩸 Darah persembahan diterima! 5 Koin mengalir ke sang Penulis.', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
        );
      } else {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('💀 Gagal memanggil entitas: ${res['error']}', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
        );
      }
    }
  }


  @override
  Widget build(BuildContext context) {
    if (isLoadingChapters) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (chapter == null) return Scaffold(appBar: AppBar(), body: const Center(child: Text('Gagal memuat chapter')));

    bool hasPrev = currentIndex > 0;
    bool hasNext = currentIndex < chapters.length - 1;

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.novelTitle, style: TextStyle(color: _textColor, fontSize: 16), maxLines: 1, overflow: TextOverflow.ellipsis),
            if (isOffline) const Text('📴 Mode Offline', style: TextStyle(color: Colors.orange, fontSize: 11)),
          ],
        ),
        backgroundColor: _bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _textColor),
        actions: [
          IconButton(
            icon: Icon(isDarkMode ? Icons.light_mode : Icons.dark_mode, color: _textColor),
            tooltip: 'Mode Malam',
            onPressed: _toggleDarkMode,
          ),
          
        IconButton(
          icon: const Icon(Icons.favorite, color: Colors.pink),
          tooltip: 'Dukung Penulis (5 Coin)',
          onPressed: _supportAuthor,
        ),
        IconButton(
            icon: Icon(isCached ? Icons.download_done : Icons.download, color: _textColor),
            tooltip: 'Download Offline',
            onPressed: _downloadChapter,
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
      // Tambahkan tombol navigasi di bawah
      bottomNavigationBar: Container(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
        decoration: BoxDecoration(
          color: _bgColor,
          border: Border(top: BorderSide(color: Colors.grey.withOpacity(0.3))),
        ),
        child: Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: hasPrev ? () => _changeChapter(currentIndex - 1) : null,
                style: OutlinedButton.styleFrom(
                  foregroundColor: _textColor,
                  side: BorderSide(color: hasPrev ? _textColor : Colors.grey),
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Bab Sebelumnya'),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: ElevatedButton(
                onPressed: hasNext ? () => _changeChapter(currentIndex + 1) : null,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5E3A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.symmetric(vertical: 12),
                ),
                child: const Text('Bab Selanjutnya'),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
