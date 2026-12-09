import 'package:unity_ads_plugin/unity_ads_plugin.dart';

class AdService {
  static const String gameId = '800446413';
  static const String rewardedPlacementId = 'BP_Rewarded_Android';
  static const String interstitialPlacementId = 'BP_Interstitial_Android';
  static const String bannerPlacementId = 'BP_Banner_Android';

  /// Inisialisasi SDK Unity Ads dengan testMode: false
  static void init() {
    UnityAds.init(
      gameId: gameId,
      testMode: false, // Production mode (iklan asli)
      onComplete: () => print('✅ Unity Ads Siap (Test Mode)'),
      onFailed: (error, message) =>
          print('❌ Unity Ads Gagal Inisialisasi: $error $message'),
    );
  }

  /// 加载并展示激励视频
  static void showRewardedAd({required Function onRewarded}) {
    UnityAds.load(
      placementId: rewardedPlacementId,
      onComplete: (placementId) {
        UnityAds.showVideoAd(
          placementId: placementId,
          onComplete: (placementId) {
            print('🎉 Iklan Rewarded Selesai');
            onRewarded();
          },
          onFailed: (placementId, error, message) =>
              print('❌ Gagal menampilkan iklan: $error $message'),
          onSkipped: (placementId) =>
              print('⏭️ Iklan dilewati oleh pengguna'),
        );
      },
      onFailed: (placementId, error, message) =>
          print('❌ Gagal memuat iklan: $error $message'),
    );
  }

  /// 加载并展示插屏广告
  static void showInterstitialAd() {
    UnityAds.load(
      placementId: interstitialPlacementId,
      onComplete: (placementId) {
        UnityAds.showVideoAd(
          placementId: placementId,
          onComplete: (placementId) => print('🎉 Iklan Interstitial Selesai'),
          onFailed: (placementId, error, message) =>
              print('❌ Gagal menampilkan iklan: $error $message'),
          onSkipped: (placementId) =>
              print('⏭️ Iklan dilewati oleh pengguna'),
        );
      },
      onFailed: (placementId, error, message) =>
          print('❌ Gagal memuat iklan: $error $message'),
    );
  }
}
