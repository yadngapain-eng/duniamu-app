import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:webview_flutter_geckoview/webview_flutter_geckoview.dart';
import 'dart:io' show Platform;
import 'package:google_fonts/google_fonts.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/home_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/profile_screen.dart';
import 'ad_service.dart';
import 'widgets/floating_mining.dart';
import 'floating_log.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  if (Platform.isAndroid) {
    WebViewPlatform.instance = GeckoWebViewPlatform();
  }
  AdService.init();
  runApp(const DuniamuApp());
}

class DuniamuApp extends StatelessWidget {
  const DuniamuApp({super.key});
  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Duniamu',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        primaryColor: const Color(0xFFFF5E3A),
        scaffoldBackgroundColor: const Color(0xFFF8FAFC),
        useMaterial3: true,
        
      snackBarTheme: SnackBarThemeData(
        backgroundColor: const Color(0xFF1E1E1E),
        contentTextStyle: const TextStyle(color: Colors.white, fontSize: 14),
        behavior: SnackBarBehavior.floating,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(8),
          side: const BorderSide(color: Colors.redAccent, width: 1.5),
        ),
        elevation: 8,
      ),
      textTheme: GoogleFonts.plusJakartaSansTextTheme(),
        colorScheme: ColorScheme.fromSeed(
          seedColor: const Color(0xFFFF5E3A),
          primary: const Color(0xFFFF5E3A),
        ),
      ),
      home: const PermissionGate(),
    );
  }
}

/// Widget yang handle permission request sebelum masuk app
class PermissionGate extends StatefulWidget {
  const PermissionGate({super.key});
  @override
  State<PermissionGate> createState() => _PermissionGateState();
}

class _PermissionGateState extends State<PermissionGate> {
  bool _checking = true;

  @override
  void initState() {
    super.initState();
    _requestPermissions();
  }

  Future<void> _requestPermissions() async {
    // Cek & minta permission yang dibutuhkan
    try {
      // 1. Notification (Android 13+)
      if (await Permission.notification.isDenied) {
        await Permission.notification.request();
      }

      // 2. Storage (Android 12-) atau Photos (Android 13+)
      if (await Permission.storage.isDenied) {
        await Permission.storage.request();
      } else if (await Permission.photos.isDenied) {
        await Permission.photos.request();
      }

      // 3. Camera (opsional)
      // if (await Permission.camera.isDenied) await Permission.camera.request();
    } catch (e) {
      debugPrint('Permission request error: $e');
    }

    // Lanjut ke app setelah permission diproses
    if (mounted) {
      Navigator.of(context).pushReplacement(
        MaterialPageRoute(builder: (_) => const MainScreen()),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            const Icon(Icons.book, size: 80, color: Color(0xFFE53935)),
            const SizedBox(height: 16),
            const Text('Duniamu', style: TextStyle(fontSize: 28, fontWeight: FontWeight.bold, color: Color(0xFFE53935))),
            const SizedBox(height: 24),
            const CircularProgressIndicator(color: Color(0xFFE53935)),
            const SizedBox(height: 16),
            const Text('Memuat...', style: TextStyle(color: Colors.grey)),
          ],
        ),
      ),
    );
  }
}

class MainScreen extends StatefulWidget {
  const MainScreen({super.key});
  @override
  State<MainScreen> createState() => _MainScreenState();
}

class _MainScreenState extends State<MainScreen> {
  int _index = 0;
  final _screens = [
    const HomeScreen(),
    const ExploreScreen(),
    const WalletScreen(),
    const ProfileScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: Stack(
        children: [
          _screens[_index],
          const FloatingMiningWidget(),
          const FloatingLog(),
        ],
      ),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        backgroundColor: Colors.white,
        indicatorColor: const Color(0xFFFF5E3A).withOpacity(0.2),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.home_outlined), selectedIcon: Icon(Icons.home, color: Color(0xFFFF5E3A)), label: 'Beranda'),
          NavigationDestination(icon: Icon(Icons.explore_outlined), selectedIcon: Icon(Icons.explore, color: Color(0xFFFF5E3A)), label: 'Jelajah'),
          NavigationDestination(icon: Icon(Icons.account_balance_wallet_outlined), selectedIcon: Icon(Icons.account_balance_wallet, color: Color(0xFFFF5E3A)), label: 'Dompet'),
          NavigationDestination(icon: Icon(Icons.person_outline), selectedIcon: Icon(Icons.person, color: Color(0xFFFF5E3A)), label: 'Akun'),
        ],
      ),
    );
  }
}
