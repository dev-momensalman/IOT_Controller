import 'package:firebase_analytics/firebase_analytics.dart';
import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_crashlytics/firebase_crashlytics.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/widgets.dart';
import '../firebase_options.dart';

/// Centralized Firebase Analytics & Crashlytics service.
/// All calls are safe no-ops when Firebase is not initialized (e.g. widget tests),
/// and no events are emitted on rapid D-Pad presses to preserve zero-latency driving.
class AnalyticsService {
  AnalyticsService._();

  static bool _initialized = false;
  static FirebaseAnalytics? _analytics;
  static FirebaseAnalyticsObserver? _observer;

  static NavigatorObserver? get observer => _observer;

  static Future<void> initialize() async {
    if (_initialized) return;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _analytics = FirebaseAnalytics.instance;
      _observer = FirebaseAnalyticsObserver(analytics: _analytics!);

      // Keep Crashlytics off in debug builds so dev errors don't pollute prod.
      await FirebaseCrashlytics.instance
          .setCrashlyticsCollectionEnabled(!kDebugMode);

      FlutterError.onError =
          FirebaseCrashlytics.instance.recordFlutterFatalError;
      PlatformDispatcher.instance.onError = (error, stack) {
        FirebaseCrashlytics.instance.recordError(error, stack, fatal: true);
        return true;
      };

      _initialized = true;
    } catch (e) {
      if (kDebugMode) {
        print('Firebase initialization error: $e');
      }
    }
  }

  static Future<void> _logEvent(
    String name, {
    Map<String, Object>? parameters,
  }) async {
    if (!_initialized || _analytics == null) return;
    try {
      await _analytics!.logEvent(name: name, parameters: parameters);
    } catch (e) {
      if (kDebugMode) {
        print('Analytics logEvent($name) error: $e');
      }
    }
  }

  static Future<void> logBtConnected() => _logEvent('bt_connect_success');

  static Future<void> logBtDisconnected() => _logEvent('bt_disconnect');

  static Future<void> logDriveModeChanged(String mode) =>
      _logEvent('drive_mode_changed', parameters: {'mode': mode});

  static Future<void> logArduinoCodeCopied() =>
      _logEvent('arduino_code_copied');

  static Future<void> logPrivacyPolicyOpened() =>
      _logEvent('privacy_policy_opened');
}
