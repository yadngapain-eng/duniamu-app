import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';

class CreatorScreen extends StatefulWidget {
  const CreatorScreen({super.key});
  @override
  State<CreatorScreen> createState() => _CreatorScreenState();
}

class _CreatorScreenState extends State<CreatorScreen> {
  List<Map<String, dynamic>> _drafts = [];
  List<dynamic> _published = [];
  Map<String, dynamic>? _stats;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    await Future.wait([_loadDrafts(), _loadPublishedNovels(), _loadStats()]);
  }

  Future<void> _loadDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final draftsJson = prefs.getStringList('creator_drafts') ?? [];
    if (!mounted) return;
    setState(() {
      _drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
    });
  }

  Future<void> _loadPublishedNovels() async {
    final res = await ApiService.get('/user/my_novels');
    if (!mounted) return;
    setState(() {
      _published = res['ok'] == true ? (res['novels'] ?? []) : [];
    });
  }

  Future<void> _loadStats() async {
    final res = await ApiService.get('/user/stats');
    if (!mounted) return;
    setState(() {
      if (res['ok'] == true) _stats = res['stats'];
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        appBar: AppBar(
          title: const Text('Creator Studio'),
          backgroundColor: const Color(0xFF121212),
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Color(0xFFE53935),
            labelColor: Color(0xFFE53935),
            unselectedLabelColor: Colors.grey,
            tabs: [Tab(text: 'Karyaku (Terbit)'), Tab(text: 'Draft Lokal')],
          ),
        ),
        body: _isLoading 
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : TabBarView(
              children: [
                _buildPublishedTab(),
                _buildDraftsTab(),
              ],
            ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            // (Kode NovelEditorScreen tetap sama, disembunyikan untuk ringkasan)
          },
          backgroundColor: const Color(0xFFE53935),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Karya Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildPublishedTab() {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        // --- STATISTIK PENULIS ---
        if (_stats != null)
          Container(
            padding: const EdgeInsets.all(16),
            margin: const EdgeInsets.only(bottom: 24),
            decoration: BoxDecoration(
              gradient: const LinearGradient(colors: [Color(0xFFE53935), Color(0xFF8B0000)]),
              borderRadius: BorderRadius.circular(16),
            ),
            child: Row(
              mainAxisAlignment: MainAxisAlignment.spaceAround,
              children: [
                Column(
                  children: [
                    const Icon(Icons.remove_red_eye, color: Colors.white70),
                    const SizedBox(height: 8),
                    Text('${_stats!['views']}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const Text('Total Pembaca', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
                Column(
                  children: [
                    const Icon(Icons.menu_book, color: Colors.white70),
                    const SizedBox(height: 8),
                    Text('${_stats!['chapters']}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const Text('Bab Ditulis', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),

        if (_published.isEmpty)
          const Center(child: Text('Belum ada karya terbit.', style: TextStyle(color: Colors.grey)))
        else
          ..._published.map((d) => Card(
            color: const Color(0xFF1A1A1A),
            margin: const EdgeInsets.only(bottom: 12),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(d['cover'] ?? '', width: 50, height: 70, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.grey[800], width: 50, height: 70)),
              ),
              title: Text(d['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: Text(d['status'] ?? 'Ongoing', style: const TextStyle(color: Colors.amber)),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
              onTap: () {
                // (Navigasi ke PublishedNovelScreen)
              },
            ),
          )),
      ],
    );
  }

  Widget _buildDraftsTab() {
    if (_drafts.isEmpty) return const Center(child: Text('Belum ada draft.', style: TextStyle(color: Colors.grey)));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _drafts.length,
      itemBuilder: (context, i) => Card(
        color: const Color(0xFF1A1A1A),
        margin: const EdgeInsets.only(bottom: 12),
        child: ListTile(
          title: Text(_drafts[i]['title'] ?? 'Draft', style: const TextStyle(color: Colors.white)),
          subtitle: Text('${(_drafts[i]['chapters'] as List).length} Bab', style: const TextStyle(color: Colors.grey)),
        ),
      ),
    );
  }
}
