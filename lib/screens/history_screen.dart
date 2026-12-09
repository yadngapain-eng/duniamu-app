import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';
import 'novel_detail_screen.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> history = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    final data = await ApiService.get('/history');
    if (mounted) {
      setState(() {
        history = data['ok'] == true ? (data['history'] ?? []) : [];
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Bacaan'), backgroundColor: Colors.white),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : history.isEmpty
              ? const Center(child: Text('Belum ada riwayat bacaan'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: history.length,
                  itemBuilder: (_, i) {
                    final h = history[i];
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: CachedNetworkImage(imageUrl: h['cover'] ?? '', width: 40, height: 60, fit: BoxFit.cover),
                        ),
                        title: Text(h['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Text('Terakhir dibaca: ${DateTime.fromMillisecondsSinceEpoch(h['read_at']).toString().substring(0, 16)}'),
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: h['novel_id']))),
                      ),
                    );
                  },
                ),
    );
  }
}
