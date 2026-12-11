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

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    final data = await ApiService.get('/user/me');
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
        final data = await ApiService.post('/reward/iklan', {});
        if (!mounted) return;
        if (data['ok'] == true) {
          final added = data['added']?.toString() ?? '0';
          final rp = ((int.tryParse(added) ?? 0) / 10).toStringAsFixed(1);
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('🩸 Persembahan diterima: +$added Koin (Rp $rp, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))')),
          );
          loadProfile();
        }
      },
    );
  }

  Future<void> withdraw() async {
    final amount = int.tryParse(_amountCtrl.text) ?? 0;
    final account = _accountCtrl.text.trim();

    if (amount < 5000) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⚰️ Nyawa tidak cukup. Minimal 5.000 Koin (Rp 500, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))')),
      );
      return;
    }
    if (account.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('👻 Tuliskan identitas dimensi tujuanmu!', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
      );
      return;
    }

    final data = await ApiService.post('/withdraw', {
      'amount': amount,
      'method': _method,
      'account': account,
    });

    if (!mounted) return;
    if (data['ok'] == true) {
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(content: Text('⏳ Permintaan penarikan sedang dikirim ke alam baka...', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
      );
      _amountCtrl.clear();
      _accountCtrl.clear();
      loadProfile();
    } else {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text('💀 ${data['error']?.toString(, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)) ?? 'Gagal'}')),
      );
    }
  }

  String _formatRupiah(int c) {
    final rp = c / 10;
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
                gradient: LinearGradient(colors: [Colors.grey[900]!, Colors.grey[800]!]),
                borderRadius: BorderRadius.circular(24),
                boxShadow: [BoxShadow(color: Colors.black.withOpacity(0.3), blurRadius: 15, offset: const Offset(0, 8))],
              ),
              child: Column(
                children: [
                  const Text('Total Saldo Koin', style: TextStyle(color: Colors.white70, fontSize: 14)),
                  Text('$coin', style: const TextStyle(color: Colors.white, fontSize: 48, fontWeight: FontWeight.bold)),
                  Text('≈ ${_formatRupiah(coin)}', style: const TextStyle(color: Colors.amber, fontSize: 18, fontWeight: FontWeight.bold)),
                  const SizedBox(height: 4),
                  const Text('10 Koin = Rp 1', style: TextStyle(color: Colors.white38, fontSize: 11)),
                ],
              ),
            ),
            const SizedBox(height: 16),
            ElevatedButton.icon(
              onPressed: tontonIklan,
              icon: const Icon(Icons.play_circle),
              label: const Text('Tonton Iklan (+5 - 30 Koin)'),
              style: ElevatedButton.styleFrom(
                backgroundColor: Colors.amber,
                foregroundColor: Colors.black,
                minimumSize: const Size(double.infinity, 50),
                shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
              ),
            ),
            const SizedBox(height: 32),
            const Align(alignment: Alignment.centerLeft, child: Text('Tarik Dana', style: TextStyle(fontSize: 18, fontWeight: FontWeight.bold))),
            const SizedBox(height: 4),
            const Align(alignment: Alignment.centerLeft, child: Text('Minimal 5.000 Koin = Rp 500', style: TextStyle(fontSize: 12, color: Colors.grey))),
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
              decoration: InputDecoration(labelText: 'Jumlah Koin (Min 5.000)', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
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
