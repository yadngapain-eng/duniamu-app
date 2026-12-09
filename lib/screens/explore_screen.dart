import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';
import 'novel_detail_screen.dart';

class ExploreScreen extends StatefulWidget {
  const ExploreScreen({super.key});
  @override
  State<ExploreScreen> createState() => _ExploreScreenState();
}

class _ExploreScreenState extends State<ExploreScreen> {
  List<dynamic> novels = [];
  String currentCat = 'Semua';
  bool isLoading = true;
  String? error;
  final cats = ['Semua', 'Horor', 'Thriller', 'Misteri', 'Urban Legend'];

  @override
  void initState() {
    super.initState();
    loadNovels('Semua');
  }

  Future<void> loadNovels(String cat) async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/novels?category=$cat');
    if (mounted) {
      setState(() {
        if (data['ok'] == true && data['novels'] != null) {
          novels = data['novels'];
        } else {
          error = data['error'] ?? 'Gagal memuat';
        }
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perpustakaan'), backgroundColor: Colors.white, elevation: 0),
      body: Column(
        children: [
          SizedBox(
            height: 50,
            child: ListView.builder(
              scrollDirection: Axis.horizontal,
              padding: const EdgeInsets.symmetric(horizontal: 16),
              itemCount: cats.length,
              itemBuilder: (_, i) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(cats[i]),
                  selected: currentCat == cats[i],
                  onSelected: (_) { setState(() => currentCat = cats[i]); loadNovels(cats[i]); },
                  selectedColor: const Color(0xFFFF5E3A),
                  labelStyle: TextStyle(color: currentCat == cats[i] ? Colors.white : Colors.black),
                ),
              ),
            ),
          ),
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A)))
              : error != null
                ? Center(child: Column(mainAxisAlignment: MainAxisAlignment.center, children: [
                    const Icon(Icons.error, size: 64, color: Colors.red),
                    const SizedBox(height: 16),
                    Text(error!, style: const TextStyle(color: Colors.red)),
                    const SizedBox(height: 16),
                    ElevatedButton(onPressed: () => loadNovels(currentCat), child: const Text('Coba Lagi')),
                  ]))
                : novels.isEmpty
                  ? const Center(child: Text('Belum ada novel di kategori ini'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(16),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
                        crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 12, mainAxisSpacing: 12,
                      ),
                      itemCount: novels.length,
                      itemBuilder: (context, i) {
                        final n = novels[i];
                        return GestureDetector(
                          onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: n['id']))),
                          child: Container(
                            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12)),
                            child: Column(
                              children: [
                                Expanded(child: ClipRRect(
                                  borderRadius: const BorderRadius.vertical(top: Radius.circular(12)),
                                  child: CachedNetworkImage(imageUrl: n['cover'] ?? '', fit: BoxFit.cover, width: double.infinity, errorWidget: (_, __, ___) => Container(color: Colors.grey[300])),
                                )),
                                Padding(padding: const EdgeInsets.all(8), child: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1, overflow: TextOverflow.ellipsis)),
                              ],
                            ),
                          ),
                        );
                      },
                    ),
          ),
        ],
      ),
    );
  }
}
