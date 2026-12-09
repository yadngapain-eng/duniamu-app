import 'package:flutter/material.dart';
import '../api_service.dart';

class CreatorScreen extends StatefulWidget {
  const CreatorScreen({super.key});
  @override
  State<CreatorScreen> createState() => _CreatorScreenState();
}

class _CreatorScreenState extends State<CreatorScreen> {
  List<dynamic> novels = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadNovels();
  }

  Future<void> loadNovels() async {
    final data = await ApiService.get('/creator/novels');
    if (mounted) {
      setState(() {
        novels = (data['ok'] == true) ? (data['novels'] ?? []) : [];
        isLoading = false;
      });
    }
  }

  Future<void> buatNovel() async {
    final titleCtrl = TextEditingController();
    final synCtrl = TextEditingController();
    final result = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Buat Novel Baru'),
        content: SingleChildScrollView(
          child: Column(mainAxisSize: MainAxisSize.min, children: [
            TextField(controller: titleCtrl, decoration: const InputDecoration(labelText: 'Judul')),
            TextField(controller: synCtrl, decoration: const InputDecoration(labelText: 'Sinopsis'), maxLines: 3),
          ]),
        ),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(onPressed: () => Navigator.pop(context, true), child: const Text('Buat')),
        ],
      ),
    );
    if (result == true && titleCtrl.text.isNotEmpty) {
      final data = await ApiService.post('/creator/novel', {
        'title': titleCtrl.text,
        'synopsis': synCtrl.text,
        'category': 'Horor',
      });
      if (data['ok'] == true) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Novel dibuat!')));
          loadNovels();
        }
      } else {
        if (mounted) ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['error'] ?? 'Gagal')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Ruang Kreator'), backgroundColor: Colors.white, elevation: 0),
      floatingActionButton: FloatingActionButton(onPressed: buatNovel, backgroundColor: const Color(0xFFFF5E3A), child: const Icon(Icons.add, color: Colors.white)),
      body: isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A)))
        : novels.isEmpty ? const Center(child: Padding(padding: EdgeInsets.all(24), child: Text('Belum punya novel. Klik + untuk buat!')))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: novels.length,
            itemBuilder: (_, i) {
              final n = novels[i];
              return Card(
                margin: const EdgeInsets.only(bottom: 12),
                child: ListTile(
                  title: Text(n['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                  subtitle: Text('Kategori: ${n['category'] ?? '-'}'),
                  trailing: const Icon(Icons.chevron_right),
                ),
              );
            },
          ),
    );
  }
}
