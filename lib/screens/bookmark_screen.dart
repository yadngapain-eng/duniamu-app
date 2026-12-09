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
  String? error;

  @override
  void initState() {
    super.initState();
    loadBookmarks();
  }

  Future<void> loadBookmarks() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/bookmarks');
    if (mounted) {
      setState(() {
        if (data['ok'] == true) bookmarks = data['bookmarks'] ?? [];
        else error = data['error'] ?? 'Gagal';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Novel Tersimpan'), backgroundColor: Colors.white, elevation: 0),
      body: isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A)))
        : error != null ? Center(child: Text(error!, style: const TextStyle(color: Colors.red)))
        : bookmarks.isEmpty ? const Center(child: Text('Belum ada bookmark'))
        : GridView.builder(
            padding: const EdgeInsets.all(16),
            gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 12, mainAxisSpacing: 12),
            itemCount: bookmarks.length,
            itemBuilder: (_, i) {
              final b = bookmarks[i];
              return GestureDetector(
                onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: b['novel_id']))),
                child: Container(
                  decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                  child: Column(children: [
                    Expanded(child: ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(12)), child: CachedNetworkImage(imageUrl: b['cover'] ?? '', fit: BoxFit.cover, width: double.infinity, errorWidget: (_, __, ___) => Container(color: Colors.grey[300])))),
                    Padding(padding: const EdgeInsets.all(8), child: Text(b['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                  ]),
                ),
              );
            },
          ),
    );
  }
}
