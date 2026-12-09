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

  Future<void> login() async {
    final data = await ApiService.post('/login', {'email': emailCtrl.text, 'password': passCtrl.text});
    if (data['token'] != null) {
      await ApiService.saveToken(data['token']);
      if (widget.onLoginSuccess != null) { widget.onLoginSuccess!(); Navigator.pop(context); }
      else ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Login Berhasil')));
    } else {
      ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(data['error'] ?? 'Gagal')));
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('Login'), backgroundColor: Colors.white),
      body: Padding(
        padding: const EdgeInsets.all(24),
        child: Column(
          children: [
            TextField(controller: emailCtrl, decoration: const InputDecoration(labelText: 'Email')),
            const SizedBox(height: 12),
            TextField(controller: passCtrl, obscureText: true, decoration: const InputDecoration(labelText: 'Password')),
            const SizedBox(height: 24),
            ElevatedButton(onPressed: login, style: ElevatedButton.styleFrom(minimumSize: const Size.fromHeight(50)), child: const Text('Masuk')),
          ],
        ),
      ),
    );
  }
}
