import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';
import '../api_service.dart';
import '../offline_cache_service.dart';

class SettingsScreen extends StatefulWidget {
  const SettingsScreen({super.key});
  @override
  State<SettingsScreen> createState() => _SettingsScreenState();
}

class _SettingsScreenState extends State<SettingsScreen> {
  bool _notificationsEnabled = true;
  int _cacheCount = 0;
  int _cacheSizeKB = 0;
  bool _isLoading = true;

  @override
  void initState() {
    super.initState();
    _loadSettings();
  }

  Future<void> _loadSettings() async {
    final prefs = await SharedPreferences.getInstance();
    final cacheInfo = await OfflineCacheService.getCacheInfo();
    if (!mounted) return;
    setState(() {
      _notificationsEnabled = prefs.getBool('notif_enabled') ?? true;
      _cacheCount = cacheInfo['count'] ?? 0;
      _cacheSizeKB = cacheInfo['size_kb'] ?? 0;
      _isLoading = false;
    });
  }

  Future<void> _toggleNotif(bool value) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool('notif_enabled', value);
    setState(() => _notificationsEnabled = value);
  }

  Future<void> _clearCache() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Hapus Cache?'),
        content: Text('Semua $_cacheCount chapter yang di-download akan dihapus.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Hapus', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await OfflineCacheService.clearAllCache();
      _loadSettings();
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('🧹 Jejak iblis (cache, backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)) berhasil dibersihkan.')));
    }
  }

  Future<void> _logout() async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (_) => AlertDialog(
        title: const Text('Keluar Akun?'),
        content: const Text('Anda akan keluar dari akun ini.'),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Batal')),
          ElevatedButton(
            onPressed: () => Navigator.pop(context, true),
            style: ElevatedButton.styleFrom(backgroundColor: Colors.red),
            child: const Text('Keluar', style: TextStyle(color: Colors.white)),
          ),
        ],
      ),
    );
    if (confirm == true) {
      await ApiService.logout();
      if (!mounted) return;
      Navigator.of(context).popUntil((route) => route.isFirst);
    }
  }

  @override
  Widget build(BuildContext context) {
    if (_isLoading) return const Scaffold(body: Center(child: CircularProgressIndicator()));

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pengaturan'),
        backgroundColor: Colors.white,
        elevation: 0,
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          // === NOTIFIKASI ===
          _sectionTitle('Notifikasi'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: SwitchListTile(
              title: const Text('Notifikasi Push'),
              subtitle: const Text('Terima pemberitahuan chapter baru'),
              value: _notificationsEnabled,
              activeColor: const Color(0xFFFF5E3A),
              onChanged: _toggleNotif,
            ),
          ),

          const SizedBox(height: 24),

          // === OFFLINE CACHE ===
          _sectionTitle('Mode Offline'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.download_done, color: Color(0xFFFF5E3A)),
                  title: const Text('Chapter Tersimpan'),
                  subtitle: Text('$_cacheCount chapter • ${(_cacheSizeKB / 1024).toStringAsFixed(2)} MB'),
                  trailing: _cacheCount > 0
                      ? TextButton(
                          onPressed: _clearCache,
                          child: const Text('Hapus', style: TextStyle(color: Colors.red)),
                        )
                      : null,
                ),
                const Divider(height: 1),
                const Padding(
                  padding: EdgeInsets.all(16),
                  child: Text(
                    'Buka chapter lalu tap ikon download untuk menyimpan ke mode offline. '
                    'Chapter yang tersimpan bisa dibaca tanpa internet.',
                    style: TextStyle(fontSize: 12, color: Colors.grey),
                  ),
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // === TENTANG APLIKASI ===
          _sectionTitle('Tentang'),
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: Column(
              children: [
                const ListTile(
                  leading: Icon(Icons.info_outline, color: Color(0xFFFF5E3A)),
                  title: Text('Versi Aplikasi'),
                  trailing: Text('2.1.0', style: TextStyle(color: Colors.grey)),
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.language, color: Color(0xFFFF5E3A)),
                  title: const Text('Website'),
                  subtitle: const Text('https://duniamu.my.id'),
                  onTap: () {
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(content: Text('🌐 Membuka portal dimensi lain...', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
                    );
                  },
                ),
                const Divider(height: 1),
                ListTile(
                  leading: const Icon(Icons.privacy_tip, color: Color(0xFFFF5E3A)),
                  title: const Text('Kebijakan Privasi'),
                  trailing: const Icon(Icons.chevron_right),
                  onTap: () {
                    showDialog(
                      context: context,
                      builder: (_) => AlertDialog(
                        title: const Text('Kebijakan Privasi'),
                        content: const SingleChildScrollView(
                          child: Text(
                            'Duniamu menghargai privasi Anda.\n\n'
                            '• Kami tidak menjual data pengguna.\n'
                            '• Data yang dikumpulkan: email, nama, riwayat bacaan.\n'
                            '• Data hanya dipakai untuk personalisasi aplikasi.\n'
                            '• Iklan pihak ketiga (Unity Ads) mungkin mengumpulkan data anonim.\n\n'
                            'Hubungi: support@duniamu.my.id untuk pertanyaan.',
                            style: TextStyle(fontSize: 13),
                          ),
                        ),
                        actions: [
                          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Tutup')),
                        ],
                      ),
                    );
                  },
                ),
              ],
            ),
          ),

          const SizedBox(height: 24),

          // === LOGOUT ===
          Card(
            elevation: 0,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(12),
              side: BorderSide(color: Colors.grey.shade200),
            ),
            child: ListTile(
              leading: const Icon(Icons.logout, color: Colors.red),
              title: const Text('Keluar Akun', style: TextStyle(color: Colors.red, fontWeight: FontWeight.bold)),
              onTap: _logout,
            ),
          ),
        ],
      ),
    );
  }

  Widget _sectionTitle(String title) {
    return Padding(
      padding: const EdgeInsets.only(left: 4, bottom: 8),
      child: Text(
        title,
        style: const TextStyle(fontSize: 14, fontWeight: FontWeight.bold, color: Colors.grey),
      ),
    );
  }
}
