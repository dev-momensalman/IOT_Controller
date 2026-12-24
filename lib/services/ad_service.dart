import 'dart:async';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';

/// Centralized service for Google Mobile Ads (AdMob) integration.
/// Handles SDK initialization, UMP consent (EEA/UK), adaptive banner sizing,
/// interstitial cooldowns, and protects the real-time driving experience.
class AdService {
  AdService._();

  static bool _initialized = false;
  static Future<void>? _initFuture;
  static InterstitialAd? _interstitialAd;
  static bool _isInterstitialLoading = false;
  static DateTime? _lastInterstitialShownAt;

  /// Minimum interval between full-screen interstitial ads on disconnect.
  static const Duration _interstitialCooldown = Duration(seconds: 90);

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

  static bool get isInitialized => _initialized;

  /// Initialize UMP consent (for EEA/UK users in release) and AdMob SDK once.
  static Future<void> initialize() {
    if (const bool.fromEnvironment('HIDE_ADS')) return Future.value();
    _initFuture ??= _initializeInternal();
    return _initFuture!;
  }

  /// Ensures AdMob initialization has completed before requesting ads.
  static Future<void> ensureInitialized() async {
    if (const bool.fromEnvironment('HIDE_ADS')) return;
    if (_initialized) return;
    await initialize();
  }

  static Future<void> _initializeInternal() async {
    try {
      if (!kDebugMode) {
        await _gatherConsentSafely();
      }
      await MobileAds.instance.initialize();
      _initialized = true;
      loadInterstitialAd();
    } catch (e) {
      if (kDebugMode) {
        print('AdMob initialization error: $e');
      }
    }
  }

  /// Runs Google UMP consent check gracefully so non-EEA devices never block.
  static Future<void> _gatherConsentSafely() async {
    final completer = Completer<void>();
    try {
      ConsentInformation.instance.requestConsentInfoUpdate(
        ConsentRequestParameters(),
        () async {
          try {
            await ConsentForm.loadAndShowConsentFormIfRequired((formError) {
              if (formError != null) {
                debugPrint('UMP consent form error: ${formError.message}');
              }
            });
          } catch (_) {}
          if (!completer.isCompleted) completer.complete();
        },
        (FormError error) {
          if (kDebugMode) {
            print('UMP requestConsentInfoUpdate error: ${error.message}');
          }
          if (!completer.isCompleted) completer.complete();
        },
      );
      await completer.future.timeout(
        const Duration(seconds: 6),
        onTimeout: () {},
      );
    } catch (_) {
      if (!completer.isCompleted) completer.complete();
    }
  }

  /// Computes an Anchored Adaptive Banner size for the current screen width,
  /// safely falling back to standard `AdSize.banner`.
  static Future<AdSize> getAdaptiveBannerSize(double widthDp) async {
    try {
      final adaptive =
          await AdSize.getCurrentOrientationAnchoredAdaptiveBannerAdSize(
        widthDp.truncate(),
      );
      return adaptive ?? AdSize.banner;
    } catch (_) {
      return AdSize.banner;
    }
  }

  /// Create and load a Banner Ad (defaults to standard size; callers should
  /// pass `getAdaptiveBannerSize` for anchored adaptive banners).
  static BannerAd createBannerAd({
    required void Function() onAdLoaded,
    void Function(LoadAdError error)? onAdFailed,
    AdSize size = AdSize.banner,
  }) {
    return BannerAd(
      adUnitId: bannerAdUnitId,
      size: size,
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
    if (!_initialized || _isInterstitialLoading || _interstitialAd != null) {
      return;
    }
    _isInterstitialLoading = true;

    try {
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
    } catch (_) {
      _isInterstitialLoading = false;
    }
  }

  /// Safely show Interstitial Ad when vehicle is fully disconnected, respecting
  /// the 90-second cooldown to prevent excessive ads on quick reconnects.
  static void showInterstitialAd({void Function()? onCompleted}) {
    final now = DateTime.now();
    final canShowCooldown = _lastInterstitialShownAt == null ||
        now.difference(_lastInterstitialShownAt!) >= _interstitialCooldown;

    if (_interstitialAd != null && canShowCooldown) {
      _lastInterstitialShownAt = now;
      _interstitialAd!.show();
      _interstitialAd = null;
      if (onCompleted != null) onCompleted();
    } else {
      loadInterstitialAd();
      if (onCompleted != null) onCompleted();
    }
  }
}
