import 'package:flutter/material.dart';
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
  final cats = ['Semua', 'Horor', 'Thriller', 'Misteri'];

  @override
  void initState() {
    super.initState();
    loadNovels('Semua');
  }

  Future<void> loadNovels(String cat) async {
    final data = await ApiService.get('/novels?category=$cat');
    if (data['ok']) setState(() => novels = data['novels']);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Perpustakaan'), backgroundColor: Colors.white, elevation: 0),
      body: Column(
        children: [
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16),
            child: Row(
              children: cats.map((c) => Padding(
                padding: const EdgeInsets.only(right: 8),
                child: ChoiceChip(
                  label: Text(c),
                  selected: currentCat == c,
                  onSelected: (_) { setState(() => currentCat = c); loadNovels(c); },
                  selectedColor: const Color(0xFFFF5E3A),
                  labelStyle: TextStyle(color: currentCat == c ? Colors.white : Colors.black),
                ),
              )).toList(),
            ),
          ),
          Expanded(
            child: GridView.builder(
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
                        Expanded(child: ClipRRect(borderRadius: const BorderRadius.vertical(top: Radius.circular(12)), child: Image.network(n['cover'] ?? '', fit: BoxFit.cover, width: double.infinity))),
                        Padding(padding: const EdgeInsets.all(8), child: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold), maxLines: 1)),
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
