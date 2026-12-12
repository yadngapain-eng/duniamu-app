import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';

// ==========================================
// 1. HALAMAN UTAMA CREATOR DASHBOARD
// ==========================================
class CreatorScreen extends StatefulWidget {
  const CreatorScreen({super.key});
  @override
  State<CreatorScreen> createState() => _CreatorScreenState();
}

class _CreatorScreenState extends State<CreatorScreen> {
  List<Map<String, dynamic>> _drafts = [];
  List<Map<String, dynamic>> _published = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadData();
  }

  Future<void> _loadData() async {
    final prefs = await SharedPreferences.getInstance();
    
    final draftsJson = prefs.getStringList('creator_drafts') ?? [];
    final publishedJson = prefs.getStringList('creator_published') ?? [];

    if (!mounted) return;
    setState(() {
      _drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      _published = publishedJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      _isLoading = false;
    });
  }

  Future<void> _deleteItem(bool isPublished, int index) async {
    final prefs = await SharedPreferences.getInstance();
    final key = isPublished ? 'creator_published' : 'creator_drafts';
    
    List<Map<String, dynamic>> list = isPublished ? _published : _drafts;
    list.removeAt(index);
    
    await prefs.setStringList(key, list.map((e) => jsonEncode(e)).toList());
    _loadData();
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
            tabs: [
              Tab(text: 'Karyaku (Terbit)'),
              Tab(text: 'Draft Lokal'),
            ],
          ),
        ),
        body: _isLoading
            ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
            : TabBarView(
                children: [
                  _buildListTab(_published, true),
                  _buildListTab(_drafts, false),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const NovelEditorScreen()));
            _loadData();
          },
          backgroundColor: const Color(0xFFE53935),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Karya Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildListTab(List<Map<String, dynamic>> list, bool isPublished) {
    if (list.isEmpty) {
      return Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(isPublished ? Icons.menu_book : Icons.edit_document, size: 80, color: Colors.grey),
            const SizedBox(height: 16),
            Text(isPublished ? 'Belum ada karya yang terbit.' : 'Belum ada draft.', style: const TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: list.length,
      itemBuilder: (context, i) {
        final d = list[i];
        final chapters = d['chapters'] as List? ?? [];
        return Card(
          color: const Color(0xFF1A1A1A),
          margin: const EdgeInsets.only(bottom: 12),
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(12),
            side: const BorderSide(color: Color(0xFF333333)),
          ),
          child: ListTile(
            contentPadding: const EdgeInsets.all(16),
            title: Text(d['title'] ?? 'Tanpa Judul', style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 8.0),
              child: Text('${chapters.length} Bab ditulis', style: const TextStyle(color: Colors.grey)),
            ),
            trailing: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                IconButton(
                  icon: const Icon(Icons.delete, color: Colors.redAccent),
                  onPressed: () => _deleteItem(isPublished, i),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
              ],
            ),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(
                builder: (_) => NovelEditorScreen(index: i, initialData: d, isPublished: isPublished)
              ));
              _loadData();
            },
          ),
        );
      },
    );
  }
}

// ==========================================
// 2. HALAMAN EDIT NOVEL
// ==========================================
class NovelEditorScreen extends StatefulWidget {
  final int? index;
  final Map<String, dynamic>? initialData;
  final bool isPublished;

  const NovelEditorScreen({super.key, this.index, this.initialData, this.isPublished = false});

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
    final key = widget.isPublished ? 'creator_published' : 'creator_drafts';
    
    final listJson = prefs.getStringList(key) ?? [];
    List<Map<String, dynamic>> list = listJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

    final newData = {
      'title': _titleCtrl.text.isEmpty ? 'Tanpa Judul' : _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'chapters': _chapters,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (widget.index != null) {
      list[widget.index!] = newData;
    } else {
      list.add(newData);
    }

    await prefs.setStringList(key, list.map((e) => jsonEncode(e)).toList());
    
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(widget.isPublished ? '💾 Perubahan disimpan (Lokal)!' : '💾 Draft berhasil disimpan!')));
    
    if (!widget.isPublished) Navigator.pop(context); // Pop only if draft
  }

  Future<void> _publish() async {
    if (_titleCtrl.text.isEmpty || _chapters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Judul dan minimal 1 Bab harus diisi!')));
      return;
    }

    setState(() => _isPublishing = true);
    
    final firstChapterContent = _chapters.first['content'] ?? '';

    // API LAMA: Hanya menerima judul, sinopsis, kategori, dan 1 konten bab.
    final res = await ApiService.post('/user/upload_novel', {
      'title': _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'content': firstChapterContent, 
    });

    setState(() => _isPublishing = false);

    if (res['ok'] == true) {
      final prefs = await SharedPreferences.getInstance();
      
      // 1. Simpan ke Daftar TERBIT (Lokal) agar tidak hilang
      final pubJson = prefs.getStringList('creator_published') ?? [];
      List<Map<String, dynamic>> pubList = pubJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      
      final newData = {
        'title': _titleCtrl.text,
        'synopsis': _synopsisCtrl.text,
        'category': _category,
        'chapters': _chapters,
        'updated_at': DateTime.now().toIso8601String(),
      };

      if (widget.isPublished && widget.index != null) {
        pubList[widget.index!] = newData; // Update yang sudah ada
      } else {
        pubList.add(newData); // Tambah baru
      }
      await prefs.setStringList('creator_published', pubList.map((e) => jsonEncode(e)).toList());

      // 2. Hapus dari DRAFT jika ini publish dari draft
      if (!widget.isPublished && widget.index != null) {
        final draftJson = prefs.getStringList('creator_drafts') ?? [];
        List<Map<String, dynamic>> drafts = draftJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
        drafts.removeAt(widget.index!);
        await prefs.setStringList('creator_drafts', drafts.map((e) => jsonEncode(e)).toList());
      }

      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Novel berhasil diterbitkan!')));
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
        title: Text(widget.isPublished ? 'Edit Karya Terbit' : (widget.index == null ? 'Novel Baru' : 'Edit Draft')),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: _isPublishing ? null : _publish,
            child: _isPublishing 
              ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white))
              : Text('PUBLISH', style: TextStyle(color: widget.isPublished ? Colors.grey : const Color(0xFFE53935), fontWeight: FontWeight.bold)),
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
              decoration: const InputDecoration(
                hintText: 'Judul Novel...',
                hintStyle: TextStyle(color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
            const Divider(color: Color(0xFF333333)),
            const SizedBox(height: 8),
            DropdownButtonFormField<String>(
              value: _category,
              dropdownColor: const Color(0xFF1E1E1E),
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Kategori',
                labelStyle: const TextStyle(color: Colors.grey),
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
              ),
              items: ['Horor', 'Thriller', 'Misteri', 'Fantasi', 'Romance'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _category = v!),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: _synopsisCtrl,
              maxLines: 4,
              style: const TextStyle(color: Colors.white),
              decoration: InputDecoration(
                labelText: 'Sinopsis',
                labelStyle: const TextStyle(color: Colors.grey),
                alignLabelWithHint: true,
                border: OutlineInputBorder(borderRadius: BorderRadius.circular(8)),
                filled: true,
                fillColor: const Color(0xFF1A1A1A),
              ),
            ),
            const SizedBox(height: 24),
            Row(
              mainAxisAlignment: MainAxisAlignment.spaceBetween,
              children: [
                const Text('Daftar Bab', style: TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.bold)),
                TextButton.icon(
                  onPressed: () async {
                    final newChapter = await Navigator.push<Map<String, dynamic>>(
                      context, 
                      MaterialPageRoute(builder: (_) => const ChapterEditorScreen())
                    );
                    if (newChapter != null) {
                      setState(() {
                        _chapters.add(newChapter);
                      });
                    }
                  },
                  icon: const Icon(Icons.add, color: Color(0xFFE53935)),
                  label: const Text('Tambah Bab', style: TextStyle(color: Color(0xFFE53935))),
                )
              ],
            ),
            _chapters.isEmpty
                ? const Padding(
                    padding: EdgeInsets.symmetric(vertical: 20),
                    child: Center(child: Text('Belum ada bab. Klik Tambah Bab.', style: TextStyle(color: Colors.grey))),
                  )
                : ListView.separated(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    itemCount: _chapters.length,
                    separatorBuilder: (_, __) => const Divider(color: Color(0xFF333333)),
                    itemBuilder: (context, i) {
                      return ListTile(
                        contentPadding: EdgeInsets.zero,
                        leading: CircleAvatar(
                          backgroundColor: const Color(0xFFE53935).withOpacity(0.2),
                          child: Text('${i + 1}', style: const TextStyle(color: Color(0xFFE53935))),
                        ),
                        title: Text(_chapters[i]['title'] ?? 'Bab ${i + 1}', style: const TextStyle(color: Colors.white)),
                        subtitle: Text('${_chapters[i]['content']?.length ?? 0} karakter', style: const TextStyle(color: Colors.grey)),
                        trailing: IconButton(
                          icon: const Icon(Icons.delete, color: Colors.red),
                          onPressed: () => setState(() => _chapters.removeAt(i)),
                        ),
                        onTap: () async {
                          final updatedChapter = await Navigator.push<Map<String, dynamic>>(
                            context,
                            MaterialPageRoute(builder: (_) => ChapterEditorScreen(
                              initialTitle: _chapters[i]['title'],
                              initialContent: _chapters[i]['content'],
                            ))
                          );
                          if (updatedChapter != null) {
                            setState(() {
                              _chapters[i] = updatedChapter;
                            });
                          }
                        },
                      );
                    },
                  ),
            const SizedBox(height: 40),
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: _saveLocal,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A1A1A),
                  side: const BorderSide(color: Color(0xFFE53935)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: Text(widget.isPublished ? 'Simpan Perubahan' : 'Simpan sebagai Draft', style: const TextStyle(color: Colors.white)),
              ),
            )
          ],
        ),
      ),
    );
  }
}

// ==========================================
// 3. HALAMAN EDIT BAB (CHAPTER EDITOR)
// ==========================================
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
        title: const Text('Tulis Bab'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
        actions: [
          TextButton(
            onPressed: () {
              if (_titleCtrl.text.isEmpty || _contentCtrl.text.isEmpty) {
                ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Isi judul dan konten bab!')));
                return;
              }
              Navigator.pop(context, {
                'title': _titleCtrl.text,
                'content': _contentCtrl.text,
              });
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
              decoration: const InputDecoration(
                hintText: 'Judul Bab (Cth: Bab 1 - Darah Pertama)',
                hintStyle: TextStyle(color: Colors.grey),
                border: InputBorder.none,
              ),
            ),
            const Divider(color: Color(0xFF333333)),
            Expanded(
              child: TextField(
                controller: _contentCtrl,
                maxLines: null,
                expands: true,
                style: const TextStyle(color: Colors.white70, fontSize: 16, height: 1.5),
                decoration: const InputDecoration(
                  hintText: 'Mulai menulis kisah horor...',
                  hintStyle: TextStyle(color: Colors.grey),
                  border: InputBorder.none,
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
