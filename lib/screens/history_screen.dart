import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import '../api_service.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  List<dynamic> history = [];
  bool isLoading = true;
  String? error;

  @override
  void initState() {
    super.initState();
    loadHistory();
  }

  Future<void> loadHistory() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/history');
    if (mounted) {
      setState(() {
        if (data['ok'] == true) history = data['history'] ?? [];
        else error = data['error'] ?? 'Gagal';
        isLoading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Baca'), backgroundColor: Colors.white, elevation: 0),
      body: isLoading ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A)))
        : error != null ? Center(child: Text(error!, style: const TextStyle(color: Colors.red)))
        : history.isEmpty ? const Center(child: Text('Belum ada riwayat'))
        : ListView.builder(
            padding: const EdgeInsets.all(16),
            itemCount: history.length,
            itemBuilder: (_, i) {
              final h = history[i];
              return ListTile(
                leading: ClipRRect(
                  borderRadius: BorderRadius.circular(6),
                  child: CachedNetworkImage(imageUrl: h['cover'] ?? '', width: 50, height: 70, fit: BoxFit.cover, errorWidget: (_, __, ___) => Container(width: 50, height: 70, color: Colors.grey[300])),
                ),
                title: Text(h['title'] ?? '', style: const TextStyle(fontWeight: FontWeight.bold)),
                subtitle: Text(DateTime.fromMillisecondsSinceEpoch(h['read_at'] ?? 0).toString().substring(0, 16), style: const TextStyle(fontSize: 11)),
              );
            },
          ),
    );
  }
}
