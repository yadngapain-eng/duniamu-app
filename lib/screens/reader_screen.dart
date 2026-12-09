import 'package:flutter/material.dart';
import '../api_service.dart';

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
  double _fontSize = 18.0;
  Color _bgColor = const Color(0xFFFFFFFF);
  Color _textColor = Colors.black;

  @override
  void initState() {
    super.initState();
    loadChapter();
    saveToHistory();
  }

  Future<void> loadChapter() async {
    final data = await ApiService.get('/chapters/${widget.chapterId}');
    if (mounted) {
      setState(() {
        chapter = data['ok'] == true ? data['chapter'] : null;
        isLoading = false;
      });
    }
  }

  Future<void> saveToHistory() async {
    await ApiService.post('/history', {'novel_id': widget.novelId, 'chapter_id': widget.chapterId});
  }

  Future<void> toggleBookmark() async {
    final data = await ApiService.post('/bookmarks', {'novel_id': widget.novelId});
    if (!mounted) return;
    if (data['ok'] == true) {
      final msg = data['action'] == 'added' ? 'Ditambahkan ke Tersimpan' : 'Dihapus dari Tersimpan';
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg)));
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
        title: Text(widget.novelTitle, style: TextStyle(color: _textColor)),
        backgroundColor: _bgColor,
        elevation: 0,
        iconTheme: IconThemeData(color: _textColor),
        actions: [
          IconButton(icon: Icon(Icons.bookmark_add, color: _textColor), onPressed: toggleBookmark),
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
