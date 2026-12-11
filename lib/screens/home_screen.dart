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
          errorMsg = resNovels['error']?.toString() ?? 'Gagal memuat data';
          isLoading = false;
        });
      }
    } catch (e) {
      if (!mounted) return;
      setState(() { errorMsg = 'Koneksi terputus'; isLoading = false; });
    }
  }

  Future<void> checkIn() async {
    final res = await ApiService.post('/checkin', {});
    if (!mounted) return;
    if (res['ok'] == true) {
      final added = res['added']?.toString() ?? '0';
      final rp = ((int.tryParse(added) ?? 0) / 10).toStringAsFixed(1);
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('🩸 Darah (Koin, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)) mengalir! +$added Koin (Rp $rp)'));
      loadData();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text('💀 Kegelapan sudah menguncimu: ${res['error']?.toString(, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)) ?? 'Gagal Check-in'}')));
    }
  }

  /// Format Rupiah dari koin (10 koin = Rp 1)
  String _formatRupiah(int coin) {
    final rp = coin / 10;
    if (rp >= 1000) {
      return 'Rp ${rp.toStringAsFixed(0)}';
    } else if (rp >= 1) {
      return 'Rp ${rp.toStringAsFixed(1)}';
    } else {
      return 'Rp ${rp.toStringAsFixed(2)}';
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
                            Text(
                              '${user!['coin'] ?? 0} Koin',
                              style: const TextStyle(fontWeight: FontWeight.bold, fontSize: 12),
                            ),
                          ],
                        ),
                      )
                  ],
                ),
                const SizedBox(height: 4),
                if (user != null)
                  Text(
                    '≈ ${_formatRupiah(user!['coin'] as int? ?? 0)}',
                    style: const TextStyle(fontSize: 11, color: Colors.grey),
                  ),
                const SizedBox(height: 16),
                Container(
                  width: double.infinity,
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFFFF5E3A), Color(0xFFFF8A65)]),
                    borderRadius: BorderRadius.circular(24),
                    boxShadow: [BoxShadow(color: const Color(0xFFFF5E3A).withOpacity(0.4), blurRadius: 15, offset: const Offset(0, 8))],
                  ),
                  child: const Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Baca Novel,\nDapat Saldo Nyata!', style: TextStyle(color: Colors.white, fontSize: 24, fontWeight: FontWeight.bold, height: 1.3)),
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
                        color: Colors.white,
                        borderRadius: BorderRadius.circular(16),
                        border: Border.all(color: const Color(0xFFFF5E3A), width: 2),
                      ),
                      child: const Row(
                        children: [
                          Icon(Icons.calendar_today, color: Color(0xFFFF5E3A)),
                          SizedBox(width: 12),
                          Expanded(child: Text('Klaim Koin Harian', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16))),
                          Icon(Icons.chevron_right, color: Colors.grey),
                        ],
                      ),
                    ),
                  ),
                const SizedBox(height: 24),
                Row(
                  mainAxisAlignment: MainAxisAlignment.spaceBetween,
                  children: [
                    const Text('Populer Hari Ini', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold)),
                    Text('${novels.length} novel', style: const TextStyle(fontSize: 12, color: Colors.grey)),
                  ],
                ),
                const SizedBox(height: 12),
                if (isLoading)
                  GridView.builder(
                    shrinkWrap: true,
                    physics: const NeverScrollableScrollPhysics(),
                    gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 2, childAspectRatio: 0.65, crossAxisSpacing: 16, mainAxisSpacing: 16),
                    itemCount: 4,
                    itemBuilder: (_, __) => Shimmer.fromColors(
                      baseColor: Colors.grey[300]!,
                      highlightColor: Colors.grey[100]!,
                      child: Container(decoration: BoxDecoration(color: Colors.white, borderRadius: BorderRadius.circular(16))),
                    ),
                  )
                else if (errorMsg != null)
                  Container(
                    padding: const EdgeInsets.all(24),
                    alignment: Alignment.center,
                    child: Column(
                      children: [
                        const Icon(Icons.wifi_off, size: 64, color: Colors.grey),
                        const SizedBox(height: 16),
                        Text(errorMsg!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.red)),
                        const SizedBox(height: 16),
                        ElevatedButton(onPressed: loadData, child: const Text('Coba Lagi')),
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
