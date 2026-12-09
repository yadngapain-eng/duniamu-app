import 'package:unity_ads_plugin/unity_ads_plugin.dart';

class AdService {
  static const String gameId = '800446413';
  static const String rewardedPlacementId = 'BP_Rewarded_Android';
  static const String interstitialPlacementId = 'BP_Interstitial_Android';

  static void init() {
    UnityAds.init(
      gameId: gameId,
      testMode: false,
      onComplete: () => print('✅ Unity Ads Siap'),
      onFailed: (error, message) => print('❌ Unity Ads Gagal: $error $message'),
    );
  }

  static void showRewardedAd({required Function onRewarded}) {
    UnityAds.load(
      placementId: rewardedPlacementId,
      onComplete: (placementId) {
        UnityAds.showVideoAd(
          placementId: placementId,
          onComplete: (placementId) => onRewarded(),
          onFailed: (placementId, error, message) => print('❌ Iklan Gagal: $error'),
          onSkipped: (placementId) => print('⏭️ Iklan dilewati'),
        );
      },
      onFailed: (placementId, error, message) => print('❌ Load Gagal: $error'),
    );
  }

  /// Tampilkan Interstitial saat ganti chapter
  static void showInterstitialAd({required Function onFinished}) {
    UnityAds.load(
      placementId: interstitialPlacementId,
      onComplete: (placementId) {
        UnityAds.showVideoAd(
          placementId: placementId,
          // Semua callback (selesai/gagal/skip) memanggil onFinished
          // agar aplikasi TIDAK macet jika iklan tidak tersedia
          onComplete: (placementId) {
            print('✅ Iklan Interstitial Selesai');
            onFinished();
          },
          onFailed: (placementId, error, message) {
            print('❌ Iklan Interstitial Gagal: $error');
            onFinished(); // Tetap lanjut ganti chapter
          },
          onSkipped: (placementId) {
            print('⏭️ Iklan Interstitial dilewati');
            onFinished(); // Tetap lanjut ganti chapter
          },
        );
      },
      onFailed: (placementId, error, message) {
        print('❌ Load Interstitial Gagal: $error');
        onFinished(); // Tetap lanjut ganti chapter
      },
    );
  }
}
