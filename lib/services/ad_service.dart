import 'package:google_mobile_ads/google_mobile_ads.dart';

class AdService {
  // =========================
  // 🔹 APP OPEN AD
  // =========================
  static AppOpenAd? _appOpenAd;
  static bool _isShowingAd = false;

  static Future<void> loadAppOpenAd() async {
    await AppOpenAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/9257395921', // ✅ Test ID
      request: const AdRequest(),
      adLoadCallback: AppOpenAdLoadCallback(
        onAdLoaded: (ad) {
          _appOpenAd = ad;
          print("✅ AppOpenAd yüklendi");
        },
        onAdFailedToLoad: (error) {
          print("❌ AppOpenAd yüklenemedi: $error");
        },
      ),
      orientation: AppOpenAd.orientationPortrait,
    );
  }

  static void showAppOpenAd() {
    if (_isShowingAd || _appOpenAd == null) return;

    _appOpenAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        _isShowingAd = false;
        ad.dispose();
        loadAppOpenAd(); // bir sonrakini hazırla
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        _isShowingAd = false;
        ad.dispose();
        loadAppOpenAd();
      },
    );

    _isShowingAd = true;
    _appOpenAd!.show();
    _appOpenAd = null;
  }

  // =========================
  // 🔹 INTERSTITIAL AD (Geçiş reklamı)
  // =========================
  static InterstitialAd? _interstitialAd;

  static void loadInterstitialAd() {
    InterstitialAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/1033173712', // ✅ Test ID
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          print("✅ Geçiş reklamı yüklendi");
        },
        onAdFailedToLoad: (error) {
          print("❌ Geçiş reklamı yüklenemedi: $error");
          _interstitialAd = null;
        },
      ),
    );
  }

  static void showInterstitialAd() {
    if (_interstitialAd == null) {
      print("⚠️ Geçiş reklamı hazır değil");
      return;
    }
    _interstitialAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadInterstitialAd(); // yeniden yükle
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadInterstitialAd();
      },
    );
    _interstitialAd!.show();
    _interstitialAd = null;
  }

  // =========================
  // 🔹 REWARDED AD (Ödüllü reklam)
  // =========================
  static RewardedAd? _rewardedAd;

  static void loadRewardedAd() {
    RewardedAd.load(
      adUnitId: 'ca-app-pub-3940256099942544/5224354917', // ✅ Test ID
      request: const AdRequest(),
      rewardedAdLoadCallback: RewardedAdLoadCallback(
        onAdLoaded: (ad) {
          _rewardedAd = ad;
          print("✅ Ödüllü reklam yüklendi");
        },
        onAdFailedToLoad: (error) {
          print("❌ Ödüllü reklam yüklenemedi: $error");
          _rewardedAd = null;
        },
      ),
    );
  }

  static void showRewardedAd({Function()? onRewardEarned}) {
    if (_rewardedAd == null) {
      print("⚠️ Ödüllü reklam hazır değil");
      return;
    }

    _rewardedAd!.fullScreenContentCallback = FullScreenContentCallback(
      onAdDismissedFullScreenContent: (ad) {
        ad.dispose();
        loadRewardedAd(); // bir sonrakini hazırla
      },
      onAdFailedToShowFullScreenContent: (ad, error) {
        ad.dispose();
        loadRewardedAd();
      },
    );

    _rewardedAd!.show(onUserEarnedReward: (ad, reward) {
      print("🎁 Kullanıcı ödül kazandı: ${reward.amount}");
      if (onRewardEarned != null) onRewardEarned();
    });

    _rewardedAd = null;
  }
}
