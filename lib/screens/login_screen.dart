import 'package:flutter/material.dart';
import '../api_service.dart';

class LoginScreen extends StatefulWidget {
  final VoidCallback? onLoginSuccess;
  const LoginScreen({super.key, this.onLoginSuccess});
  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final emailCtrl = TextEditingController();
  final passCtrl = TextEditingController();
  final nameCtrl = TextEditingController();
  bool isRegister = false;
  bool isLoading = false;
  String? error;

  Future<void> submit() async {
    if (emailCtrl.text.isEmpty || passCtrl.text.isEmpty) {
      setState(() => error = 'Isi email & password');
      return;
    }
    setState(() { isLoading = true; error = null; });

    Map<String, dynamic> data;
    if (isRegister) {
      data = await ApiService.post('/register', {
        'name': nameCtrl.text.isEmpty ? 'User' : nameCtrl.text,
        'email': emailCtrl.text,
        'password': passCtrl.text,
      });
      if (data['ok'] == true && data['user'] != null) {
        await ApiService.saveUserId(data['user']['id']);
        if (widget.onLoginSuccess != null) widget.onLoginSuccess!();
      } else {
        setState(() => error = data['error'] ?? 'Gagal daftar');
      }
    } else {
      data = await ApiService.post('/login', {
        'email': emailCtrl.text,
        'password': passCtrl.text,
      });
      if (data['ok'] == true && data['user'] != null) {
        await ApiService.saveUserId(data['user']['id']);
        if (widget.onLoginSuccess != null) widget.onLoginSuccess!();
      } else {
        setState(() => error = data['error'] ?? 'Gagal login');
      }
    }
    if (mounted) setState(() => isLoading = false);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isRegister ? 'Daftar Akun' : 'Masuk Akun'), backgroundColor: Colors.white, elevation: 0),
      body: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            const SizedBox(height: 32),
            const Icon(Icons.menu_book, size: 80, color: Color(0xFFFF5E3A)),
            const SizedBox(height: 16),
            Text(isRegister ? 'Buat Akun Baru' : 'Selamat Datang', style: const TextStyle(fontSize: 24, fontWeight: FontWeight.bold)),
            const SizedBox(height: 32),
            if (error != null) Container(
              padding: const EdgeInsets.all(12),
              margin: const EdgeInsets.only(bottom: 16),
              decoration: BoxDecoration(color: Colors.red.shade50, borderRadius: BorderRadius.circular(8)),
              child: Text(error!, style: const TextStyle(color: Colors.red)),
            ),
            if (isRegister) ...[
              TextField(
                controller: nameCtrl,
                decoration: InputDecoration(labelText: 'Nama', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
              ),
              const SizedBox(height: 16),
            ],
            TextField(
              controller: emailCtrl,
              keyboardType: TextInputType.emailAddress,
              decoration: InputDecoration(labelText: 'Email', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
            ),
            const SizedBox(height: 16),
            TextField(
              controller: passCtrl,
              obscureText: true,
              decoration: InputDecoration(labelText: 'Password', border: OutlineInputBorder(borderRadius: BorderRadius.circular(12)), filled: true, fillColor: Colors.white),
            ),
            const SizedBox(height: 24),
            SizedBox(
              width: double.infinity,
              child: ElevatedButton(
                onPressed: isLoading ? null : submit,
                style: ElevatedButton.styleFrom(
                  backgroundColor: const Color(0xFFFF5E3A),
                  foregroundColor: Colors.white,
                  padding: const EdgeInsets.all(16),
                  shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
                ),
                child: isLoading ? const CircularProgressIndicator(color: Colors.white) : Text(isRegister ? 'Daftar' : 'Masuk', style: const TextStyle(fontSize: 16, fontWeight: FontWeight.bold)),
              ),
            ),
            TextButton(
              onPressed: () => setState(() { isRegister = !isRegister; error = null; }),
              child: Text(isRegister ? 'Sudah punya akun? Masuk' : 'Belum punya akun? Daftar'),
            ),
          ],
        ),
      ),
    );
  }
}
