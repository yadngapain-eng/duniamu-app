import 'package:flutter/material.dart';
import '../api_service.dart';

class WithdrawHistoryScreen extends StatefulWidget {
  const WithdrawHistoryScreen({super.key});
  @override
  State<WithdrawHistoryScreen> createState() => _WithdrawHistoryScreenState();
}

class _WithdrawHistoryScreenState extends State<WithdrawHistoryScreen> {
  List<dynamic> withdrawals = [];
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadWithdrawals();
  }

  Future<void> loadWithdrawals() async {
    final data = await ApiService.get('/withdrawals');
    if (mounted) {
      setState(() {
        withdrawals = data['ok'] == true ? (data['withdrawals'] ?? []) : [];
        isLoading = false;
      });
    }
  }

  Color getStatusColor(String? status) {
    if (status == 'SUCCESS') return Colors.green;
    if (status == 'REJECTED') return Colors.red;
    return Colors.orange;
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Riwayat Penarikan'), backgroundColor: Colors.white),
      body: isLoading
          ? const Center(child: CircularProgressIndicator())
          : withdrawals.isEmpty
              ? const Center(child: Text('Belum ada riwayat penarikan'))
              : ListView.builder(
                  padding: const EdgeInsets.all(16),
                  itemCount: withdrawals.length,
                  itemBuilder: (_, i) {
                    final w = withdrawals[i];
                    final status = w['status'] ?? 'PENDING';
                    return Card(
                      margin: const EdgeInsets.only(bottom: 12),
                      child: ListTile(
                        leading: Icon(Icons.monetization_on, color: getStatusColor(status), size: 40),
                        title: Text('${w['amount']} Koin → ${w['method']}', style: const TextStyle(fontWeight: FontWeight.bold)),
                        subtitle: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text('Akun: ${w['account']}'),
                            Text('Status: $status', style: TextStyle(color: getStatusColor(status), fontWeight: FontWeight.bold)),
                          ],
                        ),
                      ),
                    );
                  },
                ),
    );
  }
}
