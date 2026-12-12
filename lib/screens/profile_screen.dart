import 'package:flutter/material.dart';
import '../api_service.dart';
import 'creator_screen.dart';
import 'login_screen.dart';
import 'history_screen.dart';
import 'bookmark_screen.dart';
import 'settings_screen.dart';
import 'mini_games_screen.dart';
import 'missions_screen.dart';
import 'missions_screen.dart';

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
    final data = await ApiService.get('/user/me');
    if (!mounted) return;
    setState(() {
      user = data['ok'] == true ? data['user'] : null;
      isLoading = false;
    });
  }

  @override
  Widget build(BuildContext context) {
    if (isLoading) return const Center(child: CircularProgressIndicator());
    if (user == null) return LoginScreen(onLoginSuccess: loadProfile);

    final nameStr = user!['name']?.toString() ?? 'User';
    final emailStr = user!['email']?.toString() ?? '';
    final coinStr = user!['coin']?.toString() ?? '0';

    return Scaffold(
      appBar: AppBar(title: const Text('Profil Saya'), backgroundColor: Colors.white, elevation: 0),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Column(
              children: [
                CircleAvatar(
                  radius: 50,
                  backgroundColor: const Color(0xFFFF5E3A),
                  child: Text(nameStr[0].toUpperCase(), style: const TextStyle(fontSize: 40, color: Colors.white, fontWeight: FontWeight.bold)),
                ),
                const SizedBox(height: 16),
                Text(nameStr, style: const TextStyle(fontSize: 22, fontWeight: FontWeight.bold)),
                Text(emailStr, style: const TextStyle(color: Colors.grey)),
                const SizedBox(height: 8),
                Chip(
                  avatar: const Icon(Icons.monetization_on, color: Colors.amber),
                  label: Text('$coinStr Koin', style: const TextStyle(fontWeight: FontWeight.bold)),
                  backgroundColor: Colors.amber.withOpacity(0.2),
                ),
              ],
            ),
          ),
          const SizedBox(height: 32),
          _buildMenuItem(Icons.history, 'Riwayat Bacaan', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const HistoryScreen()));
          }),
          _buildMenuItem(Icons.bookmark, 'Novel Tersimpan', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const BookmarkScreen()));
          }),
          _buildMenuItem(Icons.assignment_turned_in, 'Misi Harian', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const MissionsScreen()));
          }),
          _buildMenuItem(Icons.gamepad, 'Mini Games', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const MiniGamesScreen()));
          }),
          _buildMenuItem(Icons.settings, 'Pengaturan', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const SettingsScreen())).then((_) => loadProfile());
          }),
          _buildMenuItem(Icons.help_outline, 'Bantuan & FAQ', () {
            showDialog(context: context, builder: (_) => AlertDialog(
              title: const Text('Bantuan'),
              content: const Text('Hubungi admin di support@duniamu.my.id'),
              actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup'))],
            ));
          }),
          _buildMenuItem(Icons.create, 'Creator Center', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const CreatorScreen()));
          }),
          _buildMenuItem(Icons.assignment, 'Misi Harian', () {
            Navigator.push(context, MaterialPageRoute(builder: (_) => const MissionsScreen()));
          }),
          _buildMenuItem(Icons.logout, 'Keluar Akun', () async {
            await ApiService.logout();
            loadProfile();
          }, isRed: true),
        ],
      ),
    );
  }

  Widget _buildMenuItem(IconData icon, String title, VoidCallback onTap, {bool isRed = false}) {
    return Card(
      margin: const EdgeInsets.only(bottom: 12),
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16), side: BorderSide(color: Colors.grey.shade200)),
      child: ListTile(
        leading: Icon(icon, color: isRed ? Colors.red : const Color(0xFFFF5E3A)),
        title: Text(title, style: TextStyle(fontWeight: FontWeight.bold, color: isRed ? Colors.red : Colors.black)),
        trailing: const Icon(Icons.chevron_right, color: Colors.grey),
        onTap: onTap,
      ),
    );
  }
}
