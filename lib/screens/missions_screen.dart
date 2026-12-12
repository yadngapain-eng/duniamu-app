import 'package:flutter/material.dart';
import '../api_service.dart';

class MissionsScreen extends StatefulWidget {
  const MissionsScreen({super.key});
  @override
  State<MissionsScreen> createState() => _MissionsScreenState();
}

class _MissionsScreenState extends State<MissionsScreen> {
  List<dynamic> _missions = [];
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadMissions();
  }

  Future<void> _loadMissions() async {
    setState(() => _isLoading = true);
    final res = await ApiService.get('/missions');
    if (!mounted) return;
    setState(() {
      if (res['ok'] == true) {
        _missions = res['missions'] ?? [];
      }
      _isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0F0F0F),
      appBar: AppBar(
        title: const Text('Misi Harian', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: const Color(0xFF121212),
        foregroundColor: Colors.white,
      ),
      body: _isLoading
          ? const Center(child: CircularProgressIndicator(color: Color(0xFFE53935)))
          : ListView.builder(
              padding: const EdgeInsets.all(16),
              itemCount: _missions.length,
              itemBuilder: (context, i) {
                final m = _missions[i];
                final progress = (m['progress'] as num).toDouble();
                final total = (m['total'] as num).toDouble();
                final isCompleted = progress >= total;

                return Card(
                  color: const Color(0xFF1A1A1A),
                  margin: const EdgeInsets.only(bottom: 16),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                    side: BorderSide(color: isCompleted ? const Color(0xFFE53935) : const Color(0xFF333333)),
                  ),
                  child: Padding(
                    padding: const EdgeInsets.all(16),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text(m['title'], style: const TextStyle(color: Colors.white, fontWeight: FontWeight.bold, fontSize: 16)),
                            Row(
                              children: [
                                const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                                const SizedBox(width: 4),
                                Text('+${m['reward']}', style: const TextStyle(color: Colors.amber, fontWeight: FontWeight.bold)),
                              ],
                            )
                          ],
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: total > 0 ? progress / total : 0,
                          backgroundColor: Colors.grey[800],
                          color: const Color(0xFFE53935),
                          minHeight: 8,
                          borderRadius: BorderRadius.circular(4),
                        ),
                        const SizedBox(height: 8),
                        Row(
                          mainAxisAlignment: MainAxisAlignment.spaceBetween,
                          children: [
                            Text('${m['progress'].toInt()} / ${m['total'].toInt()}', style: const TextStyle(color: Colors.grey, fontSize: 12)),
                            if (isCompleted)
                              ElevatedButton(
                                onPressed: () {
                                  ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Misi Selesai! Hadiah diklaim.')));
                                },
                                style: ElevatedButton.styleFrom(
                                  backgroundColor: const Color(0xFFE53935),
                                  foregroundColor: Colors.white,
                                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                                  minimumSize: Size.zero,
                                ),
                                child: const Text('Klaim', style: TextStyle(fontSize: 12)),
                              )
                          ],
                        )
                      ],
                    ),
                  ),
                );
              },
            ),
    );
  }
}
