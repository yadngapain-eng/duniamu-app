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
  Map<String, dynamic> _stats = {'views': 0, 'chapters': 0};
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    setState(() => _isLoading = true);
    await _loadDrafts();
    await _loadPublishedNovels();
    await _loadStats();
    if (mounted) setState(() => _isLoading = false);
  }

  Future<void> _loadDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final draftsJson = prefs.getStringList('creator_drafts') ?? [];
    setState(() => _drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList());
  }

  Future<void> _loadPublishedNovels() async {
    final res = await ApiService.get('/user/my_novels');
    if (mounted && res['ok'] == true) setState(() => _published = res['novels'] ?? []);
  }

  Future<void> _loadStats() async {
    final res = await ApiService.get('/user/stats');
    if (mounted && res['ok'] == true) setState(() => _stats = res['stats'] ?? {'views': 0, 'chapters': 0});
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        appBar: AppBar(
          title: const Text('Creator Studio', style: TextStyle(fontWeight: FontWeight.bold)),
          backgroundColor: const Color(0xFF121212),
          foregroundColor: Colors.white,
          bottom: const TabBar(
            indicatorColor: Color(0xFFE53935),
            labelColor: Color(0xFFE53935),
            unselectedLabelColor: Colors.grey,
            tabs: [ Tab(text: 'Karyaku (Terbit)'), Tab(text: 'Draft Lokal') ],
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
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const NovelEditorScreen()));
            _loadAllData();
          },
          backgroundColor: const Color(0xFFE53935),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Karya Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildPublishedTab() {
    return Column(
      children: [
        // --- STATISTIK PENULIS ---
        Container(
          margin: const EdgeInsets.all(16),
          padding: const EdgeInsets.all(16),
          decoration: BoxDecoration(
            color: const Color(0xFF1A1A1A),
            borderRadius: BorderRadius.circular(12),
            border: Border.all(color: const Color(0xFF333333)),
          ),
          child: Row(
            mainAxisAlignment: MainAxisAlignment.spaceAround,
            children: [
              Column(
                children: [
                  Text('${_stats['views'] ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const Text('Total Pembaca', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
              Container(width: 1, height: 40, color: Colors.grey),
              Column(
                children: [
                  Text('${_stats['chapters'] ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold)),
                  const Text('Total Bab', style: TextStyle(color: Colors.grey, fontSize: 12)),
                ],
              ),
            ],
          ),
        ),
        Expanded(
          child: _published.isEmpty
              ? const Center(child: Text('Belum ada karya yang terbit.', style: TextStyle(color: Colors.grey)))
              : ListView.builder(
                  padding: const EdgeInsets.symmetric(horizontal: 16),
                  itemCount: _published.length,
                  itemBuilder: (context, i) {
                    final d = _published[i];
                    return Card(
                      color: const Color(0xFF1A1A1A),
                      margin: const EdgeInsets.only(bottom: 12),
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF333333))),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.network(d['cover'] ?? '', width: 50, height: 70, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(width: 50, height: 70, color: Colors.grey[800], child: const Icon(Icons.book, color: Colors.grey))),
                        ),
                        title: Text(d['title'] ?? 'Tanpa Judul', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
                        subtitle: Text('${d['status'] ?? 'Ongoing'} • ${d['category'] ?? 'Umum'}', style: const TextStyle(color: Colors.grey)),
                        trailing: const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
                        onTap: () async {
                          await Navigator.push(context, MaterialPageRoute(builder: (_) => PublishedNovelScreen(novelId: d['id'])));
                          _loadAllData();
                        },
                      ),
                    );
                  },
                ),
        ),
      ],
    );
  }

  Widget _buildDraftsTab() {
    if (_drafts.isEmpty) return const Center(child: Text('Belum ada draft.', style: TextStyle(color: Colors.grey)));
    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _drafts.length,
      itemBuilder: (context, i) {
        final d = _drafts[i];
        return Card(
          color: const Color(0xFF1A1A1A),
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF333333))),
          child: ListTile(
            title: Text(d['title'] ?? 'Tanpa Judul', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
            subtitle: Text('${(d['chapters'] as List).length} Bab ditulis', style: const TextStyle(color: Colors.grey)),
            trailing: const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => NovelEditorScreen(index: i, initialData: d)));
              _loadAllData();
            },
          ),
        );
      },
    );
  }
}

// --- PublishedNovelScreen & NovelEditorScreen (Sama seperti sebelumnya, dengan tambahan Status) ---
class PublishedNovelScreen extends StatefulWidget {
  final String novelId;
  const PublishedNovelScreen({super.key, required this.novelId});
  @override
  State<PublishedNovelScreen> createState() => _PublishedNovelScreenState();
}

class _PublishedNovelScreenState extends State<PublishedNovelScreen> {
  Map<String, dynamic>? _novel;
  List<dynamic> _chapters = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadNovelDetails();
  }

  Future<void> _loadNovelDetails() async {
    setState(() => _isLoading = true);
    final res = await ApiService.get('/novels/${widget.novelId}');
    if (mounted) {
      setState(() {
        if (res['ok'] == true) { _novel = res['novel']; _chapters = res['chapters'] ?? []; }
        _isLoading = false;
      });
    }
  }

  Future<void> _addChapter() async {
    final newChapter = await Navigator.push<Map<String, dynamic>>(context, MaterialPageRoute(builder: (_) => const ChapterEditorScreen()));
    if (newChapter == null) return;

    setState(() => _isLoading = true);
    final res = await ApiService.post('/user/upload_novel', {
      'novel_id': widget.novelId,
      'chapter_title': newChapter['title'],
      'content': newChapter['content'],
    });

    if (!mounted) return;
    if (res['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Bab baru ditambahkan!')));
      _loadNovelDetails();
    } else {
      setState(() => _isLoading = false);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 Gagal: ${res['error']}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: Text(_novel != null ? _novel!['title'] : 'Memuat...', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF121212),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [ IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFFE53935)), onPressed: _isLoading ? null : _addChapter) ],
      ),
      body: _isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935))) : ListView(
        padding: const EdgeInsets.all(16),
        children: [
          if (_chapters.isEmpty) const Center(child: Text('Belum ada bab.', style: TextStyle(color: Colors.grey)))
          else ..._chapters.asMap().entries.map((e) => ListTile(
            leading: CircleAvatar(backgroundColor: const Color(0xFFE53935).withOpacity(0.2), child: Text('${e.key + 1}', style: const TextStyle(color: Color(0xFFE53935)))),
            title: Text(e.value['title'] ?? 'Bab ${e.key + 1}', style: const TextStyle(color: Colors.white)),
            trailing: const Icon(Icons.check_circle, color: Colors.green, size: 20),
          )),
          const SizedBox(height: 20),
          ElevatedButton.icon(
            onPressed: _addChapter,
            icon: const Icon(Icons.add),
            label: const Text('Tambah Bab Baru'),
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white),
          )
        ],
      ),
    );
  }
}

class NovelEditorScreen extends StatefulWidget {
  final int? index;
  final Map<String, dynamic>? initialData;
  const NovelEditorScreen({super.key, this.index, this.initialData});
  @override
  State<NovelEditorScreen> createState() => _NovelEditorScreenState();
}

class _NovelEditorScreenState extends State<NovelEditorScreen> {
  final _titleCtrl = TextEditingController();
  final _synopsisCtrl = TextEditingController();
  String _category = 'Horor';
  String _status = 'Ongoing'; // <-- FITUR BARU
  List<Map<String, dynamic>> _chapters = [];
  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _titleCtrl.text = widget.initialData!['title'] ?? '';
      _synopsisCtrl.text = widget.initialData!['synopsis'] ?? '';
      _category = widget.initialData!['category'] ?? 'Horor';
      _status = widget.initialData!['status'] ?? 'Ongoing';
      _chapters = List<Map<String, dynamic>>.from(widget.initialData!['chapters'] ?? []);
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final listJson = prefs.getStringList('creator_drafts') ?? [];
    List<Map<String, dynamic>> list = listJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
    final newData = {
      'title': _titleCtrl.text.isEmpty ? 'Tanpa Judul' : _titleCtrl.text,
      'synopsis': _synopsisCtrl.text, 'category': _category, 'status': _status, 'chapters': _chapters,
    };
    if (widget.index != null) list[widget.index!] = newData; else list.add(newData);
    await prefs.setStringList('creator_drafts', list.map((e) => jsonEncode(e)).toList());
    if (!mounted) return;
    Navigator.pop(context); 
  }

  Future<void> _publish() async {
    if (_titleCtrl.text.isEmpty || _chapters.isEmpty) return;
    setState(() => _isPublishing = true);
    final res = await ApiService.post('/user/upload_novel', {
      'title': _titleCtrl.text, 'synopsis': _synopsisCtrl.text, 'category': _category,
      'status': _status, 'content': _chapters.first['content'] ?? '',
    });
    setState(() => _isPublishing = false);
    if (res['ok'] == true) {
      final prefs = await SharedPreferences.getInstance();
      if (widget.index != null) {
        final draftJson = prefs.getStringList('creator_drafts') ?? [];
        List<Map<String, dynamic>> drafts = draftJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
        drafts.removeAt(widget.index!);
        await prefs.setStringList('creator_drafts', drafts.map((e) => jsonEncode(e)).toList());
      }
      if (mounted) { Navigator.pop(context); }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: Text(widget.index == null ? 'Novel Baru (Draft)' : 'Edit Draft'),
        backgroundColor: const Color(0xFF121212), foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isPublishing ? null : _publish,
            child: _isPublishing ? const CircularProgressIndicator(color: Colors.white) : const Text('PUBLISH', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold), decoration: const InputDecoration(hintText: 'Judul Novel...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none)),
            const Divider(color: Color(0xFF333333)),
            Row(
              children: [
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _category, dropdownColor: const Color(0xFF1E1E1E), style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(labelText: 'Kategori', labelStyle: const TextStyle(color: Colors.grey), border: OutlineInputBorder(), filled: true, fillColor: const Color(0xFF1A1A1A)),
                    items: ['Horor', 'Thriller', 'Misteri', 'Fantasi', 'Romance'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _category = v!),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: DropdownButtonFormField<String>(
                    value: _status, dropdownColor: const Color(0xFF1E1E1E), style: const TextStyle(color: Colors.white),
                    decoration: InputDecoration(labelText: 'Status', labelStyle: const TextStyle(color: Colors.grey), border: OutlineInputBorder(), filled: true, fillColor: const Color(0xFF1A1A1A)),
                    items: ['Ongoing', 'Completed'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
                    onChanged: (v) => setState(() => _status = v!),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            TextField(controller: _synopsisCtrl, maxLines: 4, style: const TextStyle(color: Colors.white), decoration: InputDecoration(labelText: 'Sinopsis', labelStyle: const TextStyle(color: Colors.grey), border: OutlineInputBorder(), filled: true, fillColor: const Color(0xFF1A1A1A))),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Daftar Bab', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () async {
                    final newChapter = await Navigator.push<Map<String, dynamic>>(context, MaterialPageRoute(builder: (_) => const ChapterEditorScreen()));
                    if (newChapter != null) setState(() => _chapters.add(newChapter));
                  },
                  icon: const Icon(Icons.add, color: Color(0xFFE53935)),
                  label: const Text('Tambah Bab', style: TextStyle(color: Color(0xFFE53935))),
                )
              ],
            ),
            ..._chapters.asMap().entries.map((e) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(backgroundColor: const Color(0xFFE53935).withOpacity(0.2), child: Text('${e.key + 1}', style: const TextStyle(color: Color(0xFFE53935)))),
              title: Text(e.value['title'] ?? 'Bab', style: const TextStyle(color: Colors.white)),
              trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => _chapters.removeAt(e.key))),
            )),
            const SizedBox(height: 20),
            SizedBox(width: double.infinity, height: 50, child: ElevatedButton(onPressed: _saveLocal, style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A1A1A), side: const BorderSide(color: Color(0xFFE53935))), child: const Text('Simpan sebagai Draft', style: TextStyle(color: Colors.white)))),
          ],
        ),
      ),
    );
  }
}

class ChapterEditorScreen extends StatefulWidget {
  final String? initialTitle; final String? initialContent;
  const ChapterEditorScreen({super.key, this.initialTitle, this.initialContent});
  @override
  State<ChapterEditorScreen> createState() => _ChapterEditorScreenState();
}
class _ChapterEditorScreenState extends State<ChapterEditorScreen> {
  late TextEditingController _titleCtrl; late TextEditingController _contentCtrl;
  @override
  void initState() { super.initState(); _titleCtrl = TextEditingController(text: widget.initialTitle ?? ''); _contentCtrl = TextEditingController(text: widget.initialContent ?? ''); }
  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: const Text('Tulis Bab'), backgroundColor: const Color(0xFF121212), foregroundColor: Colors.white,
        actions: [TextButton(onPressed: () {
          if (_titleCtrl.text.isEmpty || _contentCtrl.text.isEmpty) return;
          Navigator.pop(context, {'title': _titleCtrl.text, 'content': _contentCtrl.text});
        }, child: const Text('SIMPAN', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)))],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(controller: _titleCtrl, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold), decoration: const InputDecoration(hintText: 'Judul Bab...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none)),
            const Divider(color: Color(0xFF333333)),
            Expanded(child: TextField(controller: _contentCtrl, maxLines: null, expands: true, style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5), decoration: const InputDecoration(hintText: 'Mulai menulis...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none))),
          ],
        ),
      ),
    );
  }
}
