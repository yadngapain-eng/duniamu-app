import 'package:flutter/material.dart';
import '../api_service.dart';

class ReadScreen extends StatefulWidget {
  final String chapterId;
  final String novelTitle;
  const ReadScreen({super.key, required this.chapterId, required this.novelTitle});
  @override
  State<ReadScreen> createState() => _ReadScreenState();
}

class _ReadScreenState extends State<ReadScreen> {
  Map<String, dynamic>? chapter;
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadChapter();
  }

  Future<void> loadChapter() async {
    final data = await ApiService.get('/chapters/${widget.chapterId}');
    if (mounted) {
      setState(() {
        if (data['ok'] == true) {
          chapter = data['chapter'];
        } else {
          error = data['error'] ?? 'Gagal memuat';
        }
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A))));
    if (error != null) return Scaffold(
      appBar: AppBar(title: Text(widget.novelTitle)),
      body: Center(child: Text(error!, style: const TextStyle(color: Colors.red))),
    );
    if (chapter == null) return const Scaffold(body: Center(child: Text('Chapter tidak ada')));

    return Scaffold(
      appBar: AppBar(title: Text(widget.novelTitle), backgroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(20),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(chapter!['title'] ?? '', style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 20),
            Text(chapter!['content'] ?? '', style: const TextStyle(fontSize: 16, height: 1.8, color: Color(0xFF333333))),
          ],
        ),
      ),
    );
  }
}
