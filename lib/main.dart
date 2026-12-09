import 'package:flutter/material.dart';
import 'package:permission_handler/permission_handler.dart';
import 'screens/home_screen.dart';
import 'screens/explore_screen.dart';
import 'screens/wallet_screen.dart';
import 'screens/profile_screen.dart';
import 'debug_logger.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await _requestPermissions();
  runApp(const DuniamuApp());
}

Future<void> _requestPermissions() async {
  try {
    await [
      Permission.notification,
      Permission.storage,
      Permission.photos,
    ].request();
  } catch (e) {
    // ignore
  }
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
      ),
      home: const MainScreen(),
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
  void initState() {
    super.initState();
    DebugLogger().info('App started');
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // FLOATING LOG DIHAPUS
      body: _screens[_index],
      bottomNavigationBar: BottomNavigationBar(
        currentIndex: _index,
        onTap: (i) => setState(() => _index = i),
        selectedItemColor: const Color(0xFFFF5E3A),
        unselectedItemColor: Colors.grey,
        type: BottomNavigationBarType.fixed,
        items: const [
          BottomNavigationBarItem(icon: Icon(Icons.home), label: 'Beranda'),
          BottomNavigationBarItem(icon: Icon(Icons.book), label: 'Novel'),
          BottomNavigationBarItem(icon: Icon(Icons.monetization_on), label: 'Koin'),
          BottomNavigationBarItem(icon: Icon(Icons.person), label: 'Akun'),
        ],
      ),
    );
  }
}
