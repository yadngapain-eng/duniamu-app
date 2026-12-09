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
    final data = await ApiService.get('/me');
    setState(() {
      if (data['ok']) user = data['user'];
      isLoading = false;
    });
  }

  Future<void> logout() async {
    await ApiService.logout();
    if(mounted) Navigator.pushReplacement(context, MaterialPageRoute(builder: (_) => const LoginScreen()));
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));
    if (user == null) return LoginScreen(onLoginSuccess: loadProfile);

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya'), backgroundColor: Colors.white, elevation: 0),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            CircleAvatar(radius: 40, child: Text(user!['name'][0].toUpperCase(), style: const TextStyle(fontSize: 32))),
            const SizedBox(height: 16),
            Text(user!['name'], style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold)),
            Text(user!['email'], style: const TextStyle(color: Colors.grey)),
            const SizedBox(height: 8),
            Chip(label: Text('🪙 ${user!['coin']} Koin')),
            const SizedBox(height: 32),
            ElevatedButton(onPressed: logout, style: ElevatedButton.styleFrom(backgroundColor: Colors.red), child: const Text('Keluar', style: TextStyle(color: Colors.white))),
          ],
        ),
      ),
    );
  }
}
