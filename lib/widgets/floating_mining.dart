import 'dart:async';
import 'dart:math';
import 'package:flutter/material.dart';
import '../api_service.dart';
import '../ad_service.dart';

class FloatingMiningWidget extends StatefulWidget {
  const FloatingMiningWidget({super.key});
  @override
  State<FloatingMiningWidget> createState() => _FloatingMiningWidgetState();
}

class _FloatingMiningWidgetState extends State<FloatingMiningWidget> with SingleTickerProviderStateMixin {
  int _countdown = 20;
  Timer? _timer;
  bool _isClaiming = false;
  late AnimationController _pulseController;

  @override
  void initState() {
    super.initState();
    _pulseController = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 800),
      lowerBound: 0.9,
      upperBound: 1.1,
    )..repeat(reverse: true);
    _startTimer();
  }

  void _startTimer() {
    _timer?.cancel();
    setState(() => _countdown = 20);
    _timer = Timer.periodic(const Duration(seconds: 1), (timer) {
      if (_countdown > 0) {
        setState(() => _countdown--);
      } else {
        timer.cancel();
      }
    });
  }

  // LOGIKA WEIGHTED RANDOM: Semakin besar coin, semakin kecil peluangnya
  int _generateRandomCoin() {
    double r = Random().nextDouble(); 
    return (pow(r, 3) * 399).floor() + 1;
  }

  void _onTapWidget() {
    if (_countdown > 0 || _isClaiming) return;

    setState(() => _isClaiming = true);

    // Tampilkan Iklan Rewarded
    AdService.showRewardedAd(
      onRewarded: () async {
        // Callback ini dipanggil setelah user selesai nonton iklan
        final amount = _generateRandomCoin();
        
        // Kirim ke backend
        try {
          await ApiService.post('/user/add_coin', {'amount': amount});
        } catch (e) {
          print('Gagal kirim coin ke server: $e');
        }
        
        if (mounted) {
          setState(() {
            _isClaiming = false;
            _startTimer(); // Reset timer ke 20 detik
          });
          ScaffoldMessenger.of(context).showSnackBar(
            SnackBar(content: Text('🎉 Selamat! Anda mendapatkan $amount coin!', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3)),
              backgroundColor: Colors.green,
              behavior: SnackBarBehavior.floating,
            ),
          );
        }
      },
    );
    
    // Timeout safety jika iklan gagal dimuat (misal tidak ada internet)
    Future.delayed(const Duration(seconds: 15), () {
      if (mounted && _isClaiming) {
        setState(() => _isClaiming = false);
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('👻 Entitas menolak panggilanmu. Iklan gagal dimuat.', backgroundColor: const Color(0xFF1E1E1E), behavior: SnackBarBehavior.floating, shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(8), side: const BorderSide(color: Colors.redAccent, width: 1)), duration: const Duration(seconds: 3))),
        );
      }
    });
  }

  @override
  void dispose() {
    _timer?.cancel();
    _pulseController.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    bool isReady = _countdown <= 0;

    return Positioned(
      right: 16,
      bottom: 16, // Jarak dari bawah (di atas BottomNavigationBar)
      child: GestureDetector(
        onTap: _onTapWidget,
        child: ScaleTransition(
          scale: isReady ? _pulseController : const AlwaysStoppedAnimation(1.0),
          child: Container(
            width: 70,
            height: 70,
            decoration: BoxDecoration(
              color: isReady ? const Color(0xFFFF5E3A) : Colors.grey.shade800,
              shape: BoxShape.circle,
              boxShadow: [
                BoxShadow(
                  color: isReady ? const Color(0xFFFF5E3A).withOpacity(0.5) : Colors.black26,
                  blurRadius: 10,
                  spreadRadius: 2,
                )
              ],
              border: Border.all(color: Colors.white, width: 2),
            ),
            child: Center(
              child: _isClaiming
                  ? const CircularProgressIndicator(color: Colors.white, strokeWidth: 3)
                  : isReady
                      ? const Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Icon(Icons.card_giftcard, color: Colors.white, size: 28),
                            Text('Klaim', style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.bold)),
                          ],
                        )
                      : Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            const Icon(Icons.timer, color: Colors.white70, size: 24),
                            Text('$_countdown s', style: const TextStyle(color: Colors.white, fontSize: 14, fontWeight: FontWeight.bold)),
                          ],
                        ),
            ),
          ),
        ),
      ),
    );
  }
}
