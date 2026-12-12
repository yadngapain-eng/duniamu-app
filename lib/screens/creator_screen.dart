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
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadDrafts();
  }

  Future<void> _loadDrafts() async {
    final prefs = await SharedPreferences.getInstance();
    final draftsJson = prefs.getStringList('creator_drafts') ?? [];
    setState(() {
      _drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
      _isLoading = false;
    });
  }

  Future<void> _deleteDraft(int index) async {
    final prefs = await SharedPreferences.getInstance();
    _drafts.removeAt(index);
    final draftsJson = _drafts.map((e) => jsonEncode(e)).toList();
    await prefs.setStringList('creator_drafts', draftsJson);
    _loadDrafts();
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
                  _buildPublishedTab(),
                  _buildDraftsTab(),
                ],
              ),
        floatingActionButton: FloatingActionButton.extended(
          onPressed: () async {
            await Navigator.push(context, MaterialPageRoute(builder: (_) => const NovelEditorScreen()));
            _loadDrafts();
          },
          backgroundColor: const Color(0xFFE53935),
          icon: const Icon(Icons.add, color: Colors.white),
          label: const Text('Karya Baru', style: TextStyle(color: Colors.white, fontWeight: FontWeight.bold)),
        ),
      ),
    );
  }

  Widget _buildPublishedTab() {
    return const Center(
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          Icon(Icons.menu_book, size: 80, color: Colors.grey),
          SizedBox(height: 16),
          Text('Belum ada karya yang terbit.', style: TextStyle(color: Colors.grey)),
        ],
      ),
    );
  }

  Widget _buildDraftsTab() {
    if (_drafts.isEmpty) {
      return const Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(Icons.edit_document, size: 80, color: Colors.grey),
            SizedBox(height: 16),
            Text('Belum ada draft.', style: TextStyle(color: Colors.grey)),
          ],
        ),
      );
    }

    return ListView.builder(
      padding: const EdgeInsets.all(16),
      itemCount: _drafts.length,
      itemBuilder: (context, i) {
        final d = _drafts[i];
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
                  onPressed: () => _deleteDraft(i),
                ),
                const Icon(Icons.chevron_right, color: Color(0xFFE53935)),
              ],
            ),
            onTap: () async {
              await Navigator.push(context, MaterialPageRoute(builder: (_) => NovelEditorScreen(draftIndex: i, initialData: d)));
              _loadDrafts();
            },
          ),
        );
      },
    );
  }
}

// ==========================================
// 2. HALAMAN EDIT NOVEL (INFO & LIST BAB)
// ==========================================
class NovelEditorScreen extends StatefulWidget {
  final int? draftIndex;
  final Map<String, dynamic>? initialData;
  const NovelEditorScreen({super.key, this.draftIndex, this.initialData});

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

  Future<void> _saveDraft() async {
    final prefs = await SharedPreferences.getInstance();
    final draftsJson = prefs.getStringList('creator_drafts') ?? [];
    List<Map<String, dynamic>> drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();

    final newData = {
      'title': _titleCtrl.text.isEmpty ? 'Tanpa Judul' : _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'chapters': _chapters,
      'updated_at': DateTime.now().toIso8601String(),
    };

    if (widget.draftIndex != null) {
      drafts[widget.draftIndex!] = newData;
    } else {
      drafts.add(newData);
    }

    await prefs.setStringList('creator_drafts', drafts.map((e) => jsonEncode(e)).toList());
    if (mounted) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('💾 Draft berhasil disimpan!')));
      // Jangan pop context agar user bisa lanjut edit
    }
  }

  Future<void> _publish() async {
    if (_titleCtrl.text.isEmpty || _chapters.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⚠️ Judul dan minimal 1 Bab harus diisi!')));
      return;
    }

    setState(() => _isPublishing = true);
    
    // API saat ini hanya menerima 1 konten bab pertama
    final firstChapterContent = _chapters.first['content'] ?? '';

    final res = await ApiService.post('/user/upload_novel', {
      'title': _titleCtrl.text,
      'synopsis': _synopsisCtrl.text,
      'category': _category,
      'content': firstChapterContent, 
    });

    setState(() => _isPublishing = false);

    if (res['ok'] == true) {
      if (widget.draftIndex != null) {
        final prefs = await SharedPreferences.getInstance();
        final draftsJson = prefs.getStringList('creator_drafts') ?? [];
        List<Map<String, dynamic>> drafts = draftsJson.map((e) => jsonDecode(e) as Map<String, dynamic>).toList();
        drafts.removeAt(widget.draftIndex!);
        await prefs.setStringList('creator_drafts', drafts.map((e) => jsonEncode(e)).toList());
      }
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🩸 Novel berhasil diterbitkan!')));
        Navigator.pop(context);
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 Gagal: ${res['error']}')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: Text(widget.draftIndex == null ? 'Novel Baru' : 'Edit Novel'),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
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
                    // Mengambil data dari ChapterEditorScreen
                    final newChapter = await Navigator.push<Map<String, dynamic>>(
                      context, 
                      MaterialPageRoute(builder: (_) => const ChapterEditorScreen())
                    );
                    // Jika data tidak null (user klik SIMPAN), tambahkan ke list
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
                        // Fitur Edit Bab: Buka editor dengan data yang sudah ada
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
                onPressed: _saveDraft,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFF1A1A1A),
                  side: const BorderSide(color: Color(0xFFE53935)),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: const Text('Simpan sebagai Draft', style: TextStyle(color: Colors.white)),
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
              // Kirim balik data ke halaman sebelumnya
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
