import 'package:flutter/material.dart';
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
  bool isOffline = false;
  bool isDownloading = false;
  bool isCached = false;
  double _fontSize = 18.0;
  Color _bgColor = const Color(0xFFFFFFFF);
  Color _textColor = Colors.black;

  @override
  void initState() {
    super.initState();
    loadChapter();
    saveToHistory();
    checkCached();
  }

  Future<void> loadChapter() async {
    // 1. Coba load dari cache dulu (instant)
    final cached = await OfflineCacheService.getChapter(widget.chapterId);
    if (cached != null) {
      if (mounted) {
        setState(() {
          chapter = cached;
          isLoading = false;
          isOffline = true;
        });
      }
    }

    // 2. Coba load dari API (kalau online, update cache)
    try {
      final data = await ApiService.get('/chapters/${widget.chapterId}');
      if (!mounted) return;
      if (data['ok'] == true && data['chapter'] != null) {
        setState(() {
          chapter = data['chapter'];
          isLoading = false;
          isOffline = false;
        });
        // Auto-save ke cache setelah load dari API
        final c = data['chapter'];
        await OfflineCacheService.saveChapter(
          chapterId: widget.chapterId,
          novelId: widget.novelId,
          title: c['title'] ?? '',
          content: c['content'] ?? '',
        );
        checkCached();
      } else if (cached == null) {
        setState(() {
          isLoading = false;
          isOffline = false;
        });
      }
    } catch (e) {
      // Gagal koneksi - tetap pakai cache kalau ada
      if (mounted && cached == null) {
        setState(() {
          isLoading = false;
          isOffline = true;
        });
      }
    }
  }

  Future<void> checkCached() async {
    final cached = await OfflineCacheService.isChapterCached(widget.chapterId);
    if (mounted) setState(() => isCached = cached);
  }

  Future<void> downloadChapter() async {
    if (chapter == null) return;
    setState(() => isDownloading = true);
    await OfflineCacheService.saveChapter(
      chapterId: widget.chapterId,
      novelId: widget.novelId,
      title: chapter!['title'] ?? '',
      content: chapter!['content'] ?? '',
    );
    await checkCached();
    if (!mounted) return;
    setState(() => isDownloading = false);
    ScaffoldMessenger.of(context).showSnackBar(
      const SnackBar(content: Text('Chapter tersimpan di mode offline')),
    );
  }

  Future<void> saveToHistory() async {
    await ApiService.post('/history', {'novel_id': widget.novelId, 'chapter_id': widget.chapterId});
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
      onTap: () => setState(() { _bgColor = bg; _textColor = text; }),
      child: Container(margin: const EdgeInsets.only(right: 12), width: 40, height: 40, decoration: BoxDecoration(color: bg, shape: BoxShape.circle, border: Border.all(color: Colors.grey))),
    );
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (chapter == null) return const Scaffold(body: Center(child: Text('Gagal memuat chapter')));

    return Scaffold(
      backgroundColor: _bgColor,
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.novelTitle, style: TextStyle(color: _textColor, fontSize: 16)),
            if (isOffline)
              const Text('📴 Mode Offline', style: TextStyle(color: Colors.orange, fontSize: 11)),
          ],
        ),
        backgroundColor: _bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _textColor),
        actions: [
          IconButton(
            icon: Icon(isCached ? Icons.download_done : Icons.download, color: _textColor),
            tooltip: isCached ? 'Tersimpan offline' : 'Download',
            onPressed: isDownloading ? null : downloadChapter,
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
          ],
        ),
      ),
    );
  }
}
