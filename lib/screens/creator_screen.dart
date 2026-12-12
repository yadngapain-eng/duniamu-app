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
  String _penName = 'Creator';

  @override
  void initState() {
    super.initState();
    _loadAllData();
  }

  Future<void> _loadAllData() async {
    final prefs = await SharedPreferences.getInstance();
    _penName = prefs.getString('creator_pen_name') ?? 'Creator';
    await Future.wait([_loadDrafts(), _loadPublishedNovels(), _loadStats()]);
  }

  Future<void> _editPenName() async {
    final ctrl = TextEditingController(text: _penName);
    final result = await showDialog<String>(
      context: context,
      builder: (_) => AlertDialog(
        backgroundColor: const Color(0xFF1A1A1A),
        title: const Text('Ubah Nama Pena', style: TextStyle(color: Colors.white)),
        content: TextField(
          controller: ctrl,
          style: const TextStyle(color: Colors.white),
          decoration: const InputDecoration(
            hintText: 'Masukkan Nama Pena Anda...',
            hintStyle: TextStyle(color: Colors.grey),
          ),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Batal')),
          ElevatedButton(
            style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935)),
            onPressed: () => Navigator.pop(context, ctrl.text.trim()),
            child: const Text('Simpan', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );

    if (result != null && result.isNotEmpty) {
      final prefs = await SharedPreferences.getInstance();
      await prefs.setString('creator_pen_name', result);
      
      // Sinkronisasi ke server (opsional, tidak menghalangi UI)
      ApiService.post('/user/update_pen_name', {'pen_name': result});
      
      setState(() => _penName = result);
    }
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

  Future<void> _deleteDraft(int index) async {
    final prefs = await SharedPreferences.getInstance();
    _drafts.removeAt(index);
    await prefs.setStringList('creator_drafts', _drafts.map((e) => jsonEncode(e)).toList());
    _loadDrafts();
  }

  @override
  Widget build(BuildContext context) {
    return DefaultTabController(
      length: 2,
      child: Scaffold(
        backgroundColor: const Color(0xFF0F0F0F),
        appBar: AppBar(
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const Text('Creator Studio', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 18)),
              Text('✍️ $_penName', style: const TextStyle(fontSize: 12, color: Colors.grey)),
            ],
          ),
          backgroundColor: const Color(0xFF121212),
          foregroundColor: Colors.white,
          actions: [
            IconButton(icon: const Icon(Icons.edit, color: Colors.amber), onPressed: _editPenName, tooltip: 'Ubah Nama Pena'),
          ],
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
            await Navigator.push(context, MaterialPageRoute(builder: (_) => NovelEditorScreen(penName: _penName)));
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
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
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
                    Text('${_stats!['views'] ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const Text('Total Pembaca', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
                Column(
                  children: [
                    const Icon(Icons.menu_book, color: Colors.white70),
                    const SizedBox(height: 8),
                    Text('${_stats!['chapters'] ?? 0}', style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold)),
                    const Text('Bab Ditulis', style: TextStyle(color: Colors.white70, fontSize: 12)),
                  ],
                ),
              ],
            ),
          ),
        if (_published.isEmpty)
          const Center(child: Padding(padding: EdgeInsets.all(20), child: Text('Belum ada karya terbit.', style: TextStyle(color: Colors.grey))))
        else
          ..._published.map((d) => Card(
            color: const Color(0xFF1A1A1A),
            margin: const EdgeInsets.only(bottom: 12),
            shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF333333))),
            child: ListTile(
              leading: ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: Image.network(d['cover'] ?? '', width: 50, height: 70, fit: BoxFit.cover, errorBuilder: (_, __, ___) => Container(color: Colors.grey[800], width: 50, height: 70)),
              ),
              title: Text(d['title'] ?? '', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
              subtitle: Text(d['author'] ?? _penName, style: const TextStyle(color: Colors.amber, fontSize: 12)),
              trailing: const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
              onTap: () async {
                await Navigator.push(context, MaterialPageRoute(builder: (_) => PublishedNovelScreen(novelId: d['id'])));
                _loadAllData();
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
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12), side: const BorderSide(color: Color(0xFF333333))),
        child: ListTile(
          title: Text(_drafts[i]['title'] ?? 'Draft', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
          subtitle: Text('${(_drafts[i]['chapters'] as List).length} Bab ditulis', style: const TextStyle(color: Colors.grey)),
          trailing: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              IconButton(icon: const Icon(Icons.delete, color: Colors.redAccent), onPressed: () => _deleteDraft(i)),
              const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
            ],
          ),
          onTap: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => NovelEditorScreen(index: i, initialData: _drafts[i], penName: _penName)));
            _loadAllData();
          },
        ),
      ),
    );
  }
}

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
        if (res['ok'] == true) {
          _novel = res['novel'];
          _chapters = res['chapters'] ?? [];
        }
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
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Bab baru ditambahkan ke server!')));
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
        actions: [IconButton(icon: const Icon(Icons.add_circle, color: Color(0xFFE53935)), onPressed: _isLoading ? null : _addChapter)],
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                if (_chapters.isEmpty)
                  const Center(child: Text('Belum ada bab di server.', style: TextStyle(color: Colors.grey)))
                else
                  ..._chapters.asMap().entries.map((e) => ListTile(
                    leading: CircleAvatar(backgroundColor: const Color(0xFFE53935).withOpacity(0.2), child: Text('${e.key + 1}', style: const TextStyle(color: Color(0xFFE53935)))),
                    title: Text(e.value['title'] ?? 'Bab ${e.key + 1}', style: const TextStyle(color: Colors.white)),
                    trailing: const Icon(Icons.check_circle, color: Colors.green, size: 20),
                  )),
                const SizedBox(height: 40),
                SizedBox(
                  width: double.infinity, height: 50,
                  child: ElevatedButton.icon(
                    onPressed: _addChapter, icon: const Icon(Icons.add), label: const Text('Tambah Bab Baru ke Server'),
                    style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                  ),
                )
              ],
            ),
    );
  }
}

class NovelEditorScreen extends StatefulWidget {
  final int? index;
  final Map<String, dynamic>? initialData;
  final String penName;
  const NovelEditorScreen({super.key, this.index, this.initialData, required this.penName});
  @override
  State<NovelEditorScreen> createState() => _NovelEditorScreenState();
}

class _NovelEditorScreenState extends State<NovelEditorScreen> {
  final _titleCtrl = TextEditingController();
  final _synopsisCtrl = TextEditingController();
  String _category = 'Horor';
  List<Map<String, dynamic>> _chapters = [];
  bool _isPublishing = false;

  @override
  void initState() {
    super.initState();
    if (widget.initialData != null) {
      _titleCtrl.text = widget.initialData!['title'] ?? '';
      _synopsisCtrl.text = widget.initialData!['synopsis'] ?? '';
      _category = widget.initialData!['category'] ?? 'Horor';
      _chapters = List<Map<String, dynamic>>.from(widget.initialData!['chapters'] ?? []);
    }
  }

  Future<void> _saveLocal() async {
    final prefs = await SharedPreferences.getInstance();
    final listJson = prefs.getStringList('creator_drafts') ?? [];
    List<Map<String, dynamic>> list = listJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

    final newData = {
      'title': _titleCtrl.text.isEmpty ? 'Tanpa Judul' : _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'chapters': _chapters,
    };

    if (widget.index != null) { list[widget.index!] = newData; } else { list.add(newData); }
    await prefs.setStringList('creator_drafts', list.map((e) => jsonEncode(e)).toList());
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('💾 Draft disimpan!')));
    Navigator.pop(context); 
  }

  Future<void> _publish() async {
    if (_titleCtrl.text.isEmpty || _chapters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Judul dan minimal 1 Bab harus diisi!')));
      return;
    }

    setState(() => _isPublishing = true);
    final res = await ApiService.post('/user/upload_novel', {
      'title': _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'content': _chapters.first['content'] ?? '', 
      'author': widget.penName, // Kirim Nama Pena ke server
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
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Novel diterbitkan!')));
      Navigator.pop(context);
    } else {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 Gagal: ${res['error']}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: Text(widget.index == null ? 'Novel Baru' : 'Edit Draft', style: const TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF121212),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton(
            onPressed: _isPublishing ? null : _publish,
            child: _isPublishing 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white))
              : const Text('PUBLISH', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            TextField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(hintText: 'Judul Novel...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none),
            ),
            const Divider(color: Color(0xFF333333)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _category,
              dropdownColor: const Color(0xFF1E1E1E),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: 'Kategori', labelStyle: const TextStyle(color: Colors.grey), border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), filled: true, fillColor: const Color(0xFF1A1A1A)),
              items: ['Horor', 'Thriller', 'Misteri', 'Fantasi', 'Romance'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _synopsisCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(labelText: 'Sinopsis', labelStyle: const TextStyle(color: Colors.grey), alignLabelWithHint: true, border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)), filled: true, fillColor: const Color(0xFF1A1A1A)),
            ),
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
            _chapters.isEmpty
                ? const Padding(padding: EdgeInsets.symmetric(vertical: 20), child: Center(child: Text('Belum ada bab.', style: TextStyle(color: Colors.grey))))
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _chapters.length,
                    separatorBuilder: (_, __) => const Divider(color: Color(0xFF333333)),
                    itemBuilder: (context, i) => ListTile(
                      contentPadding: EdgeInsets.zero,
                      leading: CircleAvatar(backgroundColor: const Color(0xFFE53935).withOpacity(0.2), child: Text('${i + 1}', style: const TextStyle(color: Color(0xFFE53935)))),
                      title: Text(_chapters[i]['title'] ?? 'Bab ${i + 1}', style: const TextStyle(color: Colors.white)),
                      subtitle: Text('${_chapters[i]['content']?.length ?? 0} karakter', style: const TextStyle(color: Colors.grey)),
                      trailing: IconButton(icon: const Icon(Icons.delete, color: Colors.red), onPressed: () => setState(() => _chapters.removeAt(i))),
                    ),
                  ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity, height: 50,
              child: ElevatedButton(
                onPressed: _saveLocal,
                style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFF1A1A1A), side: const BorderSide(color: Color(0xFFE53935)), shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                child: const Text('Simpan sebagai Draft', style: TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }
}

class ChapterEditorScreen extends StatefulWidget {
  final String? initialTitle;
  final String? initialContent;
  const ChapterEditorScreen({super.key, this.initialTitle, this.initialContent});
  @override
  State<ChapterEditorScreen> createState() => _ChapterEditorScreenState();
}

class _ChapterEditorScreenState extends State<ChapterEditorScreen> {
  late TextEditingController _titleCtrl;
  late TextEditingController _contentCtrl;

  @override
  void initState() {
    super.initState();
    _titleCtrl = TextEditingController(text: widget.initialTitle ?? '');
    _contentCtrl = TextEditingController(text: widget.initialContent ?? '');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: const Text('Tulis Bab', style: TextStyle(color: Colors.white)),
        backgroundColor: const Color(0xFF121212),
        iconTheme: const IconThemeData(color: Colors.white),
        actions: [
          TextButton(
            onPressed: () {
              if (_titleCtrl.text.isEmpty || _contentCtrl.text.isEmpty) return;
              Navigator.pop(context, {'title': _titleCtrl.text, 'content': _contentCtrl.text});
            },
            child: const Text('SIMPAN', style: TextStyle(color: Color(0xFFE53935), fontWeight: FontWeight.bold)),
          )
        ],
      ),
      body: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            TextField(
              controller: _titleCtrl,
              style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold),
              decoration: const InputDecoration(hintText: 'Judul Bab...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none),
            ),
            const Divider(color: Color(0xFF333333)),
            Expanded(
              child: TextField(
                controller: _contentCtrl,
                maxLines: null, expands: true,
                style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5),
                decoration: const InputDecoration(hintText: 'Mulai menulis...', hintStyle: TextStyle(color: Colors.grey), border: InputBorder.none),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
