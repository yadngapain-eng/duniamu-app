import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';
import 'reader_screen.dart';

class NovelDetailScreen extends StatefulWidget {
  final String id;
  const NovelDetailScreen({super.key, required this.id});
  @override
  State<NovelDetailScreen> createState() => _NovelDetailScreenState();
}

class _NovelDetailScreenState extends State<NovelDetailScreen> {
  Map<String, dynamic>? novel;
  List<dynamic> chapters = [];
  List<dynamic> comments = [];
  bool isLoading = true;
  String? error;
  int _userRating = 0;
  final _commentCtrl = TextEditingController();

  @override
  void initState() {
    super.initState();
    loadDetail();
    loadComments();
  }

  Future<void> loadDetail() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/novels/${widget.id}');
    if (mounted) {
      setState(() {
        if (data['ok'] == true) {
          novel = data['novel'];
          chapters = data['chapters'] ?? [];
        } else {
          error = data['error'] ?? 'Gagal memuat';
        }
        isLoading = false;
      });
    }
  }

  Future<void> loadComments() async {
    final data = await ApiService.get('/novels/${widget.id}/comments');
    if (mounted) {
      setState(() {
        comments = data['ok'] == true ? (data['comments'] ?? []) : [];
      });
    }
  }

  Future<void> submitRating(int rating) async {
    setState(() => _userRating = rating);
    final res = await ApiService.post('/rate', {'novel_id': widget.id, 'rating': rating});
    if (mounted) {
      if (res['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⭐ Rating berhasil disimpan!')));
        loadDetail(); // Refresh avg rating
      }
    }
  }

  Future<void> submitComment() async {
    if (_commentCtrl.text.isEmpty) return;
    final res = await ApiService.post('/novels/${widget.id}/comments', {'content': _commentCtrl.text});
    if (mounted) {
      if (res['ok'] == true) {
        _commentCtrl.clear();
        loadComments();
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('💬 Komentar terkirim!')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A))));
    if (error != null) return Scaffold(
      appBar: AppBar(title: const Text('Error')),
      body: Center(child: Text(error!, style: const TextStyle(color: Colors.red))),
    );
    if (novel == null) return const Scaffold(body: Center(child: Text('Novel tidak ditemukan')));

    return Scaffold(
      appBar: AppBar(title: Text(novel!['title'] ?? ''), backgroundColor: Colors.white, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- HEADER NOVEL ---
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(8),
                child: CachedNetworkImage(imageUrl: novel!['cover'] ?? '', width: 100, height: 140, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(width: 100, height: 140, color: Colors.grey[300])),
              ),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(novel!['title'] ?? '', style: const TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    const SizedBox(height: 4),
                    Text(novel!['author'] ?? '', style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 4),
                    Row(
                      children: [
                        Chip(label: Text(novel!['category'] ?? 'Horor')),
                        const SizedBox(width: 8),
                        Chip(
                          label: Text(novel!['status'] ?? 'Ongoing', style: const TextStyle(fontSize: 10)), 
                          backgroundColor: novel!['status'] == 'Completed' ? Colors.green[100] : Colors.orange[100]
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          // --- RATING BINTANG ---
          Row(
            children: [
              const Text('Rating: ', style: TextStyle(fontWeight: FontWeight.bold)),
              Text('${novel!['rating'] ?? 0.0} ', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
              ...List.generate(5, (i) => IconButton(
                icon: Icon(i < _userRating ? Icons.star : Icons.star_border, color: Colors.amber),
                onPressed: () => submitRating(i + 1),
              )),
            ],
          ),
          const SizedBox(height: 16),
          Text(novel!['synopsis'] ?? '', style: const TextStyle(color: Colors.grey, height: 1.5)),
          const SizedBox(height: 24),
          const Text('Daftar Chapter', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          if (chapters.isEmpty)
            const Padding(padding: EdgeInsets.all(20), child: Text('Belum ada chapter', style: TextStyle(color: Colors.grey)))
          else
            ...chapters.map((c) => ListTile(
              title: Text(c['title'] ?? ''),
              trailing: c['is_locked'] == 1 ? const Icon(Icons.lock, color: Colors.orange) : const Icon(Icons.chevron_right),
              onTap: () => Navigator.push(context, MaterialPageRoute(
                builder: (_) => ReaderScreen(novelId: novel!['id'], chapterId: c['id'], novelTitle: novel!['title'] ?? '')
              )),
            )),
          
          const Divider(height: 40),
          
          // --- KOMENTAR ---
          const Text('Komentar', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentCtrl,
                  decoration: const InputDecoration(hintText: 'Tulis komentar...', border: OutlineInputBorder()),
                ),
              ),
              IconButton(icon: const Icon(Icons.send, color: Color(0xFFFF5E3A)), onPressed: submitComment),
            ],
          ),
          const SizedBox(height: 12),
          if (comments.isEmpty)
            const Text('Belum ada komentar.', style: TextStyle(color: Colors.grey))
          else
            ...comments.map((c) => ListTile(
              contentPadding: EdgeInsets.zero,
              leading: CircleAvatar(child: Text(c['user_name']?[0].toUpperCase() ?? '?')),
              title: Text(c['user_name'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold)),
              subtitle: Text(c['content'] ?? ''),
            )),
          const SizedBox(height: 40),
        ],
      ),
    );
  }
}
