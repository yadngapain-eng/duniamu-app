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

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final data = await ApiService.get('/me');
    if (data['ok']) {
      final rawCoin = data['user']['coin'];
      setState(() {
        coin = (rawCoin is int) ? rawCoin : (rawCoin ?? 0).toInt();
        isLoading = false;
      });
    } else {
      setState(() => isLoading = false);
    }
  }

  Future<void> tontonIklan() async {
    final data = await ApiService.post('/reward/iklan', {});
    if (data['ok']) {
      final rawAdded = data['added'];
      final int added = (rawAdded is int) ? rawAdded : (rawAdded ?? 0).toInt();
      setState(() {
        coin = coin + added;
      });
      if (mounted) {
        ScaffoldMessenger.of(context).showSnackBar(
          SnackBar(content: Text('🎉 Dapat ' + added.toString() + ' koin!')),
        );
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet Koin'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : ListView(
              padding: const EdgeInsets.all(16),
              children: [
                Container(
                  padding: const EdgeInsets.all(24),
                  decoration: BoxDecoration(
                    gradient: const LinearGradient(
                      colors: [Color(0xFF111111), Color(0xFF333333)],
                    ),
                    borderRadius: BorderRadius.circular(16),
                  ),
                  child: Column(
                    children: [
                      const Text('Total Saldo Koin',
                          style: TextStyle(color: Colors.white70)),
                      Text('$coin',
                          style: const TextStyle(
                              color: Colors.white,
                              fontSize: 48,
                              fontWeight: FontWeight.bold)),
                      Text('Setara dengan Rp $coin',
                          style: const TextStyle(color: Colors.amber)),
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
