import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';
import 'reader_screen.dart';

class NovelDetailScreen extends StatefulWidget {
  final String id;
  const NovelDetailScreen({super.key, required this.id});
  @override
  State<NovelDetailScreen> createState() => _NovelDetailScreenState();
}

class _NovelDetailScreenState extends State<NovelDetailScreen> {
  Map<String, dynamic>? novel;
  List<dynamic> chapters = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadDetail();
  }

  Future<void> loadDetail() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/novels/${widget.id}');
    if (mounted) {
      setState(() {
        if (data['ok'] == true) {
          novel = data['novel'];
          chapters = data['chapters'] ?? [];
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
      appBar: AppBar(title: const Text('Error')),
      body: Center(child: Text(error!, style: const TextStyle(color: Colors.red))),
    );
    if (novel == null) return const Scaffold(body: Center(child: Text('Novel tidak ditemukan')));

    return Scaffold(
      appBar: AppBar(title: Text(novel!['title'] ?? ''), backgroundColor: Colors.white, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(imageUrl: novel!['cover'] ?? '', width: 100, height: 140, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(width: 100, height: 140, color: Colors.grey[300])),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(novel!['title'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(novel!['author'] ?? '', style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Chip(label: Text(novel!['category'] ?? 'Horor')),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(novel!['synopsis'] ?? '', style: const TextStyle(color: Colors.grey, height: 1.5)),
          const SizedBox(height: 24),
          const Text('Daftar Chapter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (chapters.isEmpty)
            const Padding(padding: EdgeInsets.all(20), child: Text('Belum ada chapter', style: TextStyle(color: Colors.grey)))
          else
            ...chapters.map((c) => ListTile(
              title: Text(c['title'] ?? ''),
              trailing: c['is_locked'] == 1 ? const Icon(Icons.lock, color: Colors.orange) : const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ReaderScreen(novelId: novel!['id'], chapterId: c['id'], novelTitle: novel!['title'] ?? '')
              )),
            )),
        ],
      ),
    );
  }
}
