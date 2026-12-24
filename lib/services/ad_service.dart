import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralized service for Google Mobile Ads (AdMob) integration.
/// Preloads ads in the background and protects the real-time driving experience.
class AdService {
  AdService._();

  static bool _initialized = false;
  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialLoading = false;

  /// Uses official Google test ad unit IDs in debug mode to protect the
  /// AdMob account from invalid traffic, and live production unit IDs in release.
  static String get bannerAdUnitId {
    if (Platform.isAndroid) {
      return kDebugMode
          ? 'ca-app-pub-3940256099942544/6300978111' // Android Test Banner
          : 'ca-app-pub-5650078157837633/5747869165'; // Production: RC_Banner_Info
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/2934735716'; // iOS Test Banner
    }
    return '';
  }

  static String get interstitialAdUnitId {
    if (Platform.isAndroid) {
      return kDebugMode
          ? 'ca-app-pub-3940256099942544/1033173712' // Android Test Interstitial
          : 'ca-app-pub-5650078157837633/6550135740'; // Production: RC_Interstitial_Disconnect
    } else if (Platform.isIOS) {
      return 'ca-app-pub-3940256099942544/4411468910'; // iOS Test Interstitial
    }
    return '';
  }

  /// Initialize AdMob SDK once on startup.
  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await MobileAds.instance.initialize();
      _initialized = true;
      loadInterstitialAd();
    } catch (e) {
      if (kDebugMode) {
        print('AdMob initialization error: $e');
      }
    }
  }

  /// Create and load an Adaptive Banner Ad.
  static BannerAd createBannerAd({
    required void Function() onAdLoaded,
    void Function(LoadAdError error)? onAdFailed,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: AdSize.banner,
      request: const AdRequest(),
      listener: BannerAdListener(
        onAdLoaded: (_) => onAdLoaded(),
        onAdFailedToLoad: (ad, error) {
          ad.dispose();
          if (onAdFailed != null) onAdFailed(error);
          if (kDebugMode) {
            print('Banner Ad failed to load: $error');
          }
        },
      ),
    );
  }

  /// Preload an Interstitial Ad in background.
  static void loadInterstitialAd() {
    if (_isInterstitialLoading || _interstitialAd != null) return;
    _isInterstitialLoading = true;

    InterstitialAd.load(
      adUnitId: interstitialAdUnitId,
      request: const AdRequest(),
      adLoadCallback: InterstitialAdLoadCallback(
        onAdLoaded: (ad) {
          _interstitialAd = ad;
          _isInterstitialLoading = false;
          _interstitialAd!.fullScreenContentCallback =
              FullScreenContentCallback(
            onAdDismissedFullScreenContent: (ad) {
              ad.dispose();
              _interstitialAd = null;
              loadInterstitialAd(); // Preload next
            },
            onAdFailedToShowFullScreenContent: (ad, error) {
              ad.dispose();
              _interstitialAd = null;
              loadInterstitialAd();
            },
          );
        },
        onAdFailedToLoad: (error) {
          _interstitialAd = null;
          _isInterstitialLoading = false;
          if (kDebugMode) {
            print('Interstitial failed to load: $error');
          }
        },
      ),
    );
  }

  /// Safely show Interstitial Ad when vehicle is fully disconnected or session ends.
  static void showInterstitialAd({void Function()? onCompleted}) {
    if (_interstitialAd != null) {
      _interstitialAd!.show();
      _interstitialAd = null;
      if (onCompleted != null) onCompleted();
    } else {
      loadInterstitialAd();
      if (onCompleted != null) onCompleted();
    }
  }
}
