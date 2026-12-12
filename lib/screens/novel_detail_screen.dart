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

  final _commentCtrl = TextEditingController();
  bool _isSubmittingComment = false;
  int _myRating = 0;

  @override
  void initState() {
    super.initState();
    loadDetail();
  }

  Future<void> loadDetail() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/novels/${widget.id}');
    if (!mounted) return;
    
    if (data['ok'] == true) {
      setState(() {
        novel = data['novel'];
        chapters = data['chapters'] ?? [];
      });
      await loadComments();
    } else {
      setState(() => error = data['error'] ?? 'Gagal memuat');
    }
    if (mounted) setState(() => isLoading = false);
  }

  Future<void> loadComments() async {
    final res = await ApiService.get('/novels/${widget.id}/comments');
    if (mounted && res['ok'] == true) {
      setState(() => comments = res['comments'] ?? []);
    }
  }

  Future<void> _submitRating(int rating) async {
    setState(() => _myRating = rating);
    final res = await ApiService.post('/rate', {'novel_id': widget.id, 'rating': rating});
    if (mounted) {
      if (res['ok'] == true) {
        ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('⭐ Rating berhasil dikirim!')));
        loadDetail(); // Refresh rating
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 ${res['error']}')));
      }
    }
  }

  Future<void> _submitComment() async {
    if (_commentCtrl.text.trim().isEmpty) return;
    setState(() => _isSubmittingComment = true);
    
    final res = await ApiService.post('/novels/${widget.id}/comments', {'content': _commentCtrl.text.trim()});
    
    if (mounted) {
      setState(() => _isSubmittingComment = false);
      if (res['ok'] == true) {
        _commentCtrl.clear();
        FocusScope.of(context).unfocus();
        loadComments(); // Refresh list komentar
      } else {
        ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 ${res['error']}')));
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFE53935))));
    if (error != null) return Scaffold(appBar: AppBar(title: const Text('Error')), body: Center(child: Text(error!, style: const TextStyle(color: Colors.red))));
    if (novel == null) return const Scaffold(body: Center(child: Text('Novel tidak ditemukan')));

    return Scaffold(
      backgroundColor: const Color(0xFFF8FAFC),
      appBar: AppBar(title: Text(novel!['title'] ?? ''), backgroundColor: Colors.white, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // --- INFO NOVEL ---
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
                        Chip(label: Text(novel!['status'] ?? 'Ongoing'), backgroundColor: Colors.amber.shade100),
                      ],
                    ),
                  ],
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Text(novel!['synopsis'] ?? '', style: const TextStyle(color: Colors.grey, height: 1.5)),
          
          // --- RATING SECTION ---
          const SizedBox(height: 24),
          Container(
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(12), boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.05), blurRadius: 10)]),
            child: Column(
              children: [
                Text('Rating: ${novel!['rating']} / 5.0 (${novel!['total_raters']} Penilai)', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
                const SizedBox(height: 8),
                Row(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: List.generate(5, (index) {
                    return IconButton(
                      icon: Icon(index < _myRating ? Icons.star : Icons.star_border, color: Colors.amber, size: 32),
                      onPressed: () => _submitRating(index + 1),
                    );
                  }),
                ),
                const Text('Ketuk bintang untuk memberi rating', style: TextStyle(color: Colors.grey, fontSize: 12)),
              ],
            ),
          ),

          // --- DAFTAR CHAPTER ---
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

          // --- KOMENTAR SECTION ---
          const SizedBox(height: 32),
          const Text('Komentar Pembaca', style: TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
          const SizedBox(height: 8),
          
          // Input Komentar
          Row(
            children: [
              Expanded(
                child: TextField(
                  controller: _commentCtrl,
                  decoration: InputDecoration(
                    hintText: 'Tulis komentar...',
                    filled: true,
                    fillColor: Colors.white,
                    contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
                    border: OutlineInputBorder(borderRadius: BorderRadius.circular(30), borderSide: BorderSide.none),
                  ),
                ),
              ),
              const SizedBox(width: 8),
              CircleAvatar(
                backgroundColor: const Color(0xFFFF5E3A),
                child: _isSubmittingComment 
                  ? const SizedBox(width: 20, height: 20, child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2))
                  : IconButton(icon: const Icon(Icons.send, color: Colors.white, size: 20), onPressed: _submitComment),
              )
            ],
          ),
          const SizedBox(height: 16),
          
          // List Komentar
          if (comments.isEmpty)
            const Text('Belum ada komentar. Jadilah yang pertama!', style: TextStyle(color: Colors.grey))
          else
            ...comments.map((c) => Card(
              margin: const EdgeInsets.only(bottom: 8),
              child: ListTile(
                leading: CircleAvatar(backgroundColor: const Color(0xFFFF5E3A), child: Text((c['user_name'] ?? 'U')[0].toUpperCase(), style: const TextStyle(color: Colors.white))),
                title: Text(c['user_name'] ?? 'User', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14)),
                subtitle: Text(c['content'] ?? ''),
              ),
            )),
        ],
      ),
    );
  }
}
