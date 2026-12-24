import 'package:flutter/material.dart';
import 'package:google_mobile_ads/google_mobile_ads.dart';
import '../services/ad_service.dart';

/// Policy-safe Anchored Adaptive Banner container:
/// - Wraps the ad in `SafeArea(top: false)` for Android 15/16 Edge-to-Edge.
/// - Centers the banner with a subtle top divider to prevent accidental clicks.
/// - Optionally hides when the soft keyboard is open (`TerminalScreen`).
class AdBannerBar extends StatefulWidget {
  final bool hideWhenKeyboardOpen;

  const AdBannerBar({
    super.key,
    this.hideWhenKeyboardOpen = false,
  });

  @override
  State<AdBannerBar> createState() => _AdBannerBarState();
}

class _AdBannerBarState extends State<AdBannerBar> {
  BannerAd? _bannerAd;
  bool _isLoaded = false;
  bool _loadStarted = false;

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (!_loadStarted) {
      _loadStarted = true;
      _loadAdaptiveBanner();
    }
  }

  Future<void> _loadAdaptiveBanner() async {
    final width = MediaQuery.sizeOf(context).width;
    await AdService.ensureInitialized();
    if (!mounted || !AdService.isInitialized) return;

    final size = await AdService.getAdaptiveBannerSize(width);
    if (!mounted) return;

    final ad = AdService.createBannerAd(
      size: size,
      onAdLoaded: () {
        if (mounted) {
          setState(() => _isLoaded = true);
        }
      },
      onAdFailed: (_) {
        if (mounted) {
          setState(() {
            _isLoaded = false;
            _bannerAd = null;
          });
        }
      },
    );
    _bannerAd = ad;
    ad.load();
  }

  @override
  void dispose() {
    _bannerAd?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final keyboardOpen = MediaQuery.viewInsetsOf(context).bottom > 0;
    if (widget.hideWhenKeyboardOpen && keyboardOpen) {
      return const SizedBox.shrink();
    }

    if (!_isLoaded || _bannerAd == null) {
      return const SizedBox.shrink();
    }

    return ColoredBox(
      color: const Color(0xFF08090C),
      child: SafeArea(
        top: false,
        child: Container(
          decoration: BoxDecoration(
            border: Border(
              top: BorderSide(color: Colors.white.withOpacity(0.08)),
            ),
          ),
          padding: const EdgeInsets.only(top: 6, bottom: 4),
          alignment: Alignment.center,
          width: double.infinity,
          height: _bannerAd!.size.height.toDouble() + 10,
          child: SizedBox(
            width: _bannerAd!.size.width.toDouble(),
            height: _bannerAd!.size.height.toDouble(),
            child: AdWidget(ad: _bannerAd!),
          ),
        ),
      ),
    );
  }
}
