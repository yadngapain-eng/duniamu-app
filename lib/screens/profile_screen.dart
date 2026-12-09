import 'package:flutter/material.dart';
import '../api_service.dart';
import 'login_screen.dart';

class ProfileScreen extends StatefulWidget {
  const ProfileScreen({super.key});
  @override
  State<ProfileScreen> createState() => _ProfileScreenState();
}

class _ProfileScreenState extends State<ProfileScreen> {
  Map<String, dynamic>? user;
  bool isLoading = true;

  @override
  void initState() {
    super.initState();
    loadProfile();
  }

  Future<void> loadProfile() async {
    setState(() => isLoading = true);
    final userId = await ApiService.getUserId();
    if (userId == null) {
      setState(() { user = null; isLoading = false; });
      return;
    }
    final data = await ApiService.get('/user/me');
    if (mounted) {
      setState(() {
        user = (data['ok'] == true) ? data['user'] : null;
        isLoading = false;
      });
    }
  }

  Future<void> logout() async {
    await ApiService.logout();
    if (mounted) loadProfile();
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator(color: Color(0xFFFF5E3A))));

    if (user == null) {
      return LoginScreen(onLoginSuccess: loadProfile);
    }

    final name = user!['name'] ?? 'Pengguna';
    final email = user!['email'] ?? '';
    final coin = (user!['coin'] is int) ? user!['coin'] : 0;

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya'), backgroundColor: Colors.white, elevation: 0),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              CircleAvatar(
                radius: 50,
                backgroundColor: const Color(0xFFFF5E3A),
                child: Text(
                  name.toString().isNotEmpty ? name.toString()[0].toUpperCase() : 'U',
                  style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold),
                ),
              ),
              const SizedBox(height: 16),
              Text(name, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
              Text(email, style: const TextStyle(color: Colors.grey)),
              const SizedBox(height: 16),
              Chip(
                avatar: const Icon(Icons.monetization_on, color: Colors.amber),
                label: Text('$coin Koin', style: const TextStyle(fontWeight: FontWeight.bold)),
                backgroundColor: Colors.amber.shade100,
              ),
              const SizedBox(height: 32),
              SizedBox(
                width: double.infinity,
                child: ElevatedButton.icon(
                  onPressed: logout,
                  icon: const Icon(Icons.logout),
                  label: const Text('Keluar Akun'),
                  style: ElevatedButton.styleFrom(
                    backgroundColor: Colors.red,
                    foregroundColor: Colors.white,
                    padding: const EdgeInsets.all(16),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
