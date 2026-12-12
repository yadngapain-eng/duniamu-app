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
  List<dynamic> filteredNovels = [];
  bool isLoading = true;
  String selectedCategory = 'Semua';
  final TextEditingController _searchController = TextEditingController();
  final categories = ['Semua', 'Horor', 'Thriller', 'Misteri'];

  @override
  void initState() {
    super.initState();
    loadNovels();
  }

  Future<void> loadNovels() async {
    final res = await ApiService.get('/novels');
    if (mounted) {
      setState(() {
        novels = res['novels'] ?? [];
        filteredNovels = novels;
        isLoading = false;
      });
    }
  }

  void filterData() {
    setState(() {
      filteredNovels = novels.where((n) {
        final matchCategory = selectedCategory == 'Semua' || n['category'] == selectedCategory;
        final matchSearch = n['title'].toString().toLowerCase().contains(_searchController.text.toLowerCase());
        return matchCategory && matchSearch;
      }).toList();
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: TextField(
          controller: _searchController,
          decoration: const InputDecoration(
            hintText: 'Cari judul novel...',
            border: InputBorder.none,
            prefixIcon: Icon(Icons.search),
          ),
          onChanged: (_) => filterData(),
        ),
        backgroundColor: const Color(0xFF121212),
        elevation: 0,
        iconTheme: const IconThemeData(color: Colors.white),
      ),
      body: Column(
        children: [
          // Category Chips
          SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Row(
              children: categories.map((cat) {
                final isSelected = selectedCategory == cat;
                return Padding(
                  padding: const EdgeInsets.only(right: 8),
                  child: ChoiceChip(
                    label: Text(cat),
                    selected: isSelected,
                    onSelected: (_) {
                      setState(() => selectedCategory = cat);
                      filterData();
                    },
                    selectedColor: const Color(0xFFE53935),
                    labelStyle: TextStyle(color: isSelected ? Colors.white : Colors.white70, fontWeight: FontWeight.bold),
                    backgroundColor: const Color(0xFF1E1E1E),
                    side: const BorderSide(color: Color(0xFF333333)),
                  ),
                );
              }).toList(),
            ),
          ),
          // Grid Novel
          Expanded(
            child: isLoading
              ? const Center(child: CircularProgressIndicator())
              : filteredNovels.isEmpty
                ? const Center(child: Text('Novel tidak ditemukan'))
                : GridView.builder(
                    padding: const EdgeInsets.all(16),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 16, mainAxisSpacing: 16),
                    itemCount: filteredNovels.length,
                    itemBuilder: (context, i) {
                      final n = filteredNovels[i];
                      return GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: n['id']))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(imageUrl: n['cover'] ?? '', width: double.infinity, fit: BoxFit.cover),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1),
                            Text(n['author'] ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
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
