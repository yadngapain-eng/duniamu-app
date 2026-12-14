import 'package:flutter/material.dart';
import '../api_service.dart';
import '../ad_service.dart';
import 'withdraw_history_screen.dart';

class WalletScreen extends StatefulWidget {
  const WalletScreen({super.key});
  @override
  State<WalletScreen> createState() => _WalletScreenState();
}

class _WalletScreenState extends State<WalletScreen> {
  int coin = 0;
  bool isLoading = true;
  final _amountCtrl = TextEditingController();
  final _accountCtrl = TextEditingController();
  String _method = 'DANA';

  // Business Logic dari API
  int _minWithdraw = 5000;
  int _coinPerRupiah = 10;

  @override
  void initState() {
    super.initState();
    _loadBusinessConfig();
    loadProfile();
  }

  void _loadBusinessConfig() {
    _minWithdraw = ApiService.getBusinessInt('min_withdraw_coin', fallback: 5000);
    _coinPerRupiah = ApiService.getBusinessInt('coin_per_rupiah', fallback: 10);
  }

  Future<void> loadProfile() async {
    final data = await ApiService.get(ApiService.getEndpoint('user_me'));
    if (!mounted) return;
    setState(() {
      final c = data['ok'] == true ? data['user']['coin'] : 0;
      coin = (c is int) ? c : (c is num) ? c.toInt() : 0;
      isLoading = false;
    });
  }

  void tontonIklan() {
    AdService.showRewardedAd(
      onRewarded: () async {
        final data = await ApiService.post(ApiService.getEndpoint('reward'), {});
        if (!mounted) return;
        if (data['ok'] == true) {
          final added = data['added']?.toString() ?? '0';
          final rp = ((int.tryParse(added) ?? 0) / _coinPerRupiah).toStringAsFixed(1);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('🩸 Persembahan diterima: +$added Koin (Rp $rp)')),
          );
          loadProfile();
        }
      },
    );
  }

  Future<void> withdraw() async {
    final amount = int.tryParse(_amountCtrl.text) ?? 0;
    final account = _accountCtrl.text.trim();

    if (amount < _minWithdraw) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('⚰️ Minimal $_minWithdraw Koin (Rp ${(_minWithdraw / _coinPerRupiah).toStringAsFixed(0)})')),
      );
      return;
    }
    if (account.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('👻 Tuliskan identitas dimensi tujuanmu!')),
      );
      return;
    }

    final data = await ApiService.post(ApiService.getEndpoint('withdraw'), {
      'amount': amount,
      'method': _method,
      'account': account,
    });

    if (!mounted) return;
    if (data['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⏳ Permintaan penarikan sedang dikirim ke alam baka...')),
      );
      _amountCtrl.clear();
      _accountCtrl.clear();
      loadProfile();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('💀 ${data['error']?.toString() ?? 'Gagal'}')),
      );
    }
  }

  String _formatRupiah(int c) {
    final rp = c / _coinPerRupiah;
    return rp >= 1 ? 'Rp ${rp.toStringAsFixed(1)}' : 'Rp ${rp.toStringAsFixed(2)}';
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    return Scaffold(
      appBar: AppBar(
        title: const Text('Dompet & Withdraw'),
        backgroundColor: Colors.white,
        actions: [
          IconButton(
            icon: const Icon(Icons.history, color: Color(0xFFFF5E3A)),
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const WithdrawHistoryScreen())),
          ),
        ],
      ),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(16),
        child: Column(
          children: [
            Container(
              width: double.infinity,
              padding: const EdgeInsets.all(24),
              decoration: BoxDecoration(
                gradient: const LinearGradient(colors: [Color(0xFF1A1A1A), Color(0xFF000000)]),
                borderRadius: BorderRadius.circular(24),
              ),
              child: Column(
                children: [
                  const Text('Total Saldo Koin', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  Text('$coin', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                  Text('≈ ${_formatRupiah(coin)}', style: const TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  Text('$_coinPerRupiah Koin = Rp 1', style: const TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: tontonIklan,
              icon: const Icon(Icons.play_circle),
              label: Text('Tonton Iklan (+${ApiService.getBusinessInt('ad_reward_min', fallback: 5)} - ${ApiService.getBusinessInt('ad_reward_max', fallback: 30)} Koin)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text('Tarik Dana', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            Align(alignment: Alignment.centerLeft, child: Text('Minimal $_minWithdraw Koin = Rp ${(_minWithdraw / _coinPerRupiah).toStringAsFixed(0)}', style: const TextStyle(fontSize: 12, color: Colors.grey))),
            const SizedBox(height: 12),
            DropdownButtonFormField<String>(
              value: _method,
              decoration: InputDecoration(border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              items: ['DANA', 'OVO', 'Pulsa'].map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
              onChanged: (v) => setState(() => _method = v!),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _accountCtrl,
              keyboardType: TextInputType.phone,
              decoration: InputDecoration(labelText: 'Nomor HP / Akun', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
            ),
            const SizedBox(height: 12),
            TextField(
              controller: _amountCtrl,
              keyboardType: TextInputType.number,
              decoration: InputDecoration(labelText: 'Jumlah Koin (Min $_minWithdraw)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
            ),
            const SizedBox(height: 16),
            ElevatedButton(
              onPressed: withdraw,
              style: ElevatedButton.styleFrom(
                backgroundColor: const Color(0xFFFF5E3A),
                foregroundColor: Colors.white,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
              child: const Text('Proses Penarikan', style: TextStyle(fontWeight: FontWeight.bold, fontSize: 16)),
            ),
          ],
        ),
      ),
    );
  }
}
