import 'package:flutter/material.dart';
import '../api_service.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int coin = 0;
  bool isLoading = true;
  String? error;
  String? userName;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() { isLoading = true; error = null; });
    final data = await ApiService.get('/user/me');
    if (mounted) {
      setState(() {
        if (data['ok'] == true && data['user'] != null) {
          final rawCoin = data['user']['coin'];
          coin = (rawCoin is int) ? rawCoin : 0;
          userName = data['user']['name'];
        } else {
          error = data['error'] ?? 'Login dulu untuk lihat koin';
        }
        isLoading = false;
      });
    }
  }

  Future<void> tontonIklan() async {
    if (userName == null) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('Login dulu di menu Akun!')),
      );
      return;
    }

    final data = await ApiService.post('/reward/iklan', {});
    if (!mounted) return;
    if (data['ok'] == true) {
      final rawAdded = data['added'];
      final int added = (rawAdded is int) ? rawAdded : 0;
      setState(() => coin = coin + added);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('🎉 Dapat $added koin!')),
      );
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(data['error'] ?? 'Gagal klaim')),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet Koin'),
        backgroundColor: Colors.white,
        elevation: 0,
        actions: [
          IconButton(onPressed: loadProfile, icon: const Icon(Icons.refresh))
        ],
      ),
      body: isLoading
        ? const Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A)))
        : error != null
          ? Center(
              child: Padding(
                padding: const EdgeInsets.all(24),
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    const Icon(Icons.lock_outline, size: 64, color: Colors.orange),
                    const SizedBox(height: 16),
                    Text(error!, textAlign: TextAlign.center, style: const TextStyle(color: Colors.grey)),
                    const SizedBox(height: 16),
                    ElevatedButton(
                      onPressed: loadProfile,
                      style: ElevatedButton.styleFrom(backgroundColor: const Color(0xFFFF5E3A)),
                      child: const Text('Coba Lagi', style: TextStyle(color: Colors.white)),
                    ),
                  ],
                ),
              ),
            )
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(colors: [Color(0xFF111111), Color(0xFF333333)]),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      Text('Halo, $userName', style: const TextStyle(color: Colors.white70, fontSize: 14)),
                      const SizedBox(height: 8),
                      const Text('Total Saldo Koin', style: TextStyle(color: Colors.white70)),
                      Text('$coin', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                      Text('Setara dengan Rp $coin', style: const TextStyle(color: Colors.amber)),
                    ],
                  ),
                ),
                const SizedBox(height: 16),
                ElevatedButton.icon(
                  onPressed: tontonIklan,
                  icon: const Icon(Icons.play_circle),
                  label: const Text('Tonton Iklan (+1 - 100 Koin)'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.amber,
                    foregroundColor: Colors.black,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ],
            ),
    );
  }
}
