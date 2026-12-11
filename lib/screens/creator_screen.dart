import 'package:flutter/material.dart';
import '../api_service.dart';

class CreatorScreen extends StatefulWidget {
  const CreatorScreen({super.key});
  @override
  State<CreatorScreen> createState() => _CreatorScreenState();
}

class _CreatorScreenState extends State<CreatorScreen> {
  final _titleController = TextEditingController();
  final _synopsisController = TextEditingController();
  final _contentController = TextEditingController();
  bool _isLoading = false;

  Future<void> _uploadNovel() async {
    if (_titleController.text.isEmpty || _contentController.text.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('👻 Entitas tidak bisa menulis tanpa Judul dan Isi Bab!', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))));
      return;
    }
    setState(() => _isLoading = true);

    // Mengirim data ke endpoint /user/upload_novel (harus dibuat di Worker)
    final data = await ApiService.post('/user/upload_novel', {
      'title': _titleController.text,
      'synopsis': _synopsisController.text,
      'content': _contentController.text,
      'category': 'Umum',
    });

    setState(() => _isLoading = false);

    if (data['ok'] == true) {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('📜 Kitab terkutuk berhasil disegel ke database!', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))));
        _titleController.clear();
        _synopsisController.clear();
        _contentController.clear();
      }
    } else {
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 Segel gagal: ${data['error']}', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dashboard Kreator'),
        backgroundColor: const Color(0xFFFF5E3A),
        foregroundColor: Colors.white,
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            const Text('Tulis Novel Baru', style: TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            const SizedBox(height: 16),
            TextField(
              controller: _titleController,
              decoration: const InputDecoration(labelText: 'Judul Novel', border: OutlineInputBorder()),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _synopsisController,
              decoration: const InputDecoration(labelText: 'Sinopsis (Opsional)', border: OutlineInputBorder()),
              maxLines: 3,
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _contentController,
              decoration: const InputDecoration(labelText: 'Isi Bab 1', border: OutlineInputBorder()),
              maxLines: 10,
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: _isLoading ? null : _uploadNovel,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5E3A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                ),
                child: _isLoading 
                  ? const CircularProgressIndicator(color: Colors.white) 
                  : const Text('Unggah Novel', style: TextStyle(fontSize: 16)),
              ),
            )
          ],
        ),
      ),
    );
  }
}
