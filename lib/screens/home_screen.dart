import 'package:flutter/material.dart';
import 'package:cached_network_image/cached_network_image.dart';
import 'package:shimmer/shimmer.dart';
import '../api_service.dart';
import 'novel_detail_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});
  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  List<dynamic> novels = [];
  Map<String, dynamic>? user;
  bool isLoading = true;
  String? errorMsg;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => loadData());
  }

  Future<void> loadData() async {
    setState(() { isLoading = true; errorMsg = null; });
    try {
      final resNovels = await ApiService.get('/novels');
      final resUser = await ApiService.get('/user/me');
      if (!mounted) return;
      if (resNovels['ok'] == true) {
        setState(() {
          novels = resNovels['novels'] ?? [];
          user = resUser['ok'] == true ? resUser['user'] : null;
          isLoading = false;
        });
      } else {
        setState(() {
          // Error dari ApiService sudah berupa pesan horor
          errorMsg = resNovels['error']?.toString() ?? 'Portal menuju Duniamu tertutup oleh kabut gaib.';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { errorMsg = 'Sinyal terputus... Kabut gaib menghalangi pandanganmu. Pastikan kau terhubung ke internet, atau arsip terkutuk ini akan tetap terkunci.'; isLoading = false; });
    }
  }

  Future<void> checkIn() async {
    final res = await ApiService.post('/checkin', {});
    if (!mounted) return;
    if (res['ok'] == true) {
      final added = res['added']?.toString() ?? '0';
      final rp = ((int.tryParse(added) ?? 0) / 10).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('🩸 Darah mengalir! +$added Koin (Rp $rp)')));
      loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 ${res['error']?.toString() ?? 'Kegelapan sudah menguncimu'}')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: RefreshIndicator(
          onRefresh: loadData,
          child: SingleChildScrollView(
            physics: const AlwaysScrollableScrollPhysics(),
            padding: const EdgeInsets.all(16),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Duniamu', style: TextStyle(fontSize: 24, fontWeight: FontWeight.bold, color: Color(0xFFFF5E3A))),
                    if (user != null)
                      Container(
                        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
                        decoration: BoxDecoration(color: Colors.amber.withOpacity(0.2), borderRadius: BorderRadius.circular(20)),
                        child: Row(
                          children: [
                            const Icon(Icons.monetization_on, color: Colors.amber, size: 18),
                            const SizedBox(width: 4),
                            Text('${user!['coin'] ?? 0} Koin', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12)),
                          ],
                        ),
                      )
                  ],
                ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF8B0000), Color(0xFF1A1A1A)]),
                    borderRadius: BorderRadius.circular(24),
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Baca Kisah Terkutuk,\nPetik Koin Darah!', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, height: 1.3)),
                      SizedBox(height: 8),
                      Text('Kumpulkan koin dan tarik ke DANA/OVO.\n10 Koin = Rp 1', style: TextStyle(color: Colors.white70, fontSize: 13)),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                if (user != null)
                  GestureDetector(
                    onTap: checkIn,
                    child: Container(
                      padding: const EdgeInsets.all(16),
                      decoration: BoxDecoration(
                        color: const Color(0xFF1E1E1E),
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFE53935), width: 1.5),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.calendar_today, color: Color(0xFFE53935)),
                          SizedBox(width: 12),
                          Expanded(child: Text('Klaim Koin Harian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16, color: Colors.white))),
                          Icon(Icons.chevron_right, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                const Text('Kutukan Terpopuler', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                const SizedBox(height: 12),
                if (isLoading)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 16, mainAxisSpacing: 16),
                    itemCount: 4,
                    itemBuilder: (_, __) => Shimmer.fromColors(
                      baseColor: Colors.grey[800]!,
                      highlightColor: Colors.grey[700]!,
                      child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
                    ),
                  )
                else if (errorMsg != null)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        const Icon(Icons.signal_wifi_connected_no_internet_4, size: 72, color: Colors.redAccent),
                        const SizedBox(height: 16),
                        Text(
                          errorMsg!,
                          textAlign: TextAlign.center,
                          style: const TextStyle(color: Colors.redAccent, fontSize: 14, fontStyle: FontStyle.italic, height: 1.5),
                        ),
                        const SizedBox(height: 24),
                        ElevatedButton(
                          onPressed: loadData,
                          style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFE53935), foregroundColor: Colors.white, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12))),
                          child: const Text('Buka Portal Kembali', style: TextStyle(fontWeight: FontWeight.bold)),
                        ),
                      ],
                    ),
                  )
                else if (novels.isEmpty)
                  const Center(child: Padding(padding: EdgeInsets.all(32), child: Text('Belum ada novel untuk ditampilkan.')))
                else
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 16, mainAxisSpacing: 16),
                    itemCount: novels.length,
                    itemBuilder: (context, i) {
                      final n = novels[i];
                      return GestureDetector(
                        onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => NovelDetailScreen(id: n['id']))),
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Expanded(
                              child: ClipRRect(
                                borderRadius: BorderRadius.circular(16),
                                child: CachedNetworkImage(
                                  imageUrl: n['cover']?.toString() ?? '',
                                  width: double.infinity,
                                  fit: BoxFit.cover,
                                  placeholder: (_, __) => Container(color: Colors.grey[200]),
                                  errorWidget: (_, __, ___) => Container(color: Colors.grey[300], child: const Icon(Icons.book)),
                                ),
                              ),
                            ),
                            const SizedBox(height: 8),
                            Text(n['title']?.toString() ?? '', style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 14), maxLines: 1, overflow: TextOverflow.ellipsis),
                            Text(n['author']?.toString() ?? '', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                          ],
                        ),
                      );
                    },
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
