import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';
import 'novel_detail_screen.dart';

class BookmarkScreen extends StatefulWidget {
  const BookmarkScreen({super.key});
  @override
  State<BookmarkScreen> createState() => _BookmarkScreenState();
}

class _BookmarkScreenState extends State<BookmarkScreen> {
  List<dynamic> bookmarks = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadBookmarks();
  }

  Future<void> loadBookmarks() async {
    final data = await ApiService.get('/bookmarks');
    if (mounted) {
      setState(() {
        bookmarks = data['ok'] == true ? (data['bookmarks'] ?? []) : [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novel Tersimpan'), backgroundColor: Colors.white),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : bookmarks.isEmpty
              ? const Center(child: Text('Belum ada novel tersimpan'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: bookmarks.length,
                  itemBuilder: (_, i) {
                    final b = bookmarks[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(imageUrl: b['cover'] ?? '', width: 40, height: 60, fit: BoxFit.cover),
                        ),
                        title: Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text(b['author'] ?? ''),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: b['novel_id']))),
                      ),
                    );
                  },
                ),
    );
  }
}
