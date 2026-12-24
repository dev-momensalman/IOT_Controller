// Generated for Firebase project: khaleek-moemen (Arduino Bluetooth Car RC)
import 'package:firebase_core/firebase_core.dart' show FirebaseOptions;
import 'package:flutter/foundation.dart'
    show defaultTargetPlatform, TargetPlatform;

class DefaultFirebaseOptions {
  static FirebaseOptions get currentPlatform {
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        return android;
      default:
        throw UnsupportedError(
          'DefaultFirebaseOptions are only configured for Android.',
        );
    }
  }

  static const FirebaseOptions android = FirebaseOptions(
    apiKey: 'AIzaSyByLAYnI3q1au7m6xBS0qef9lTu-ROmgxY',
    appId: '1:885027917856:android:3dab3aafd350a9dcd2ac45',
    messagingSenderId: '885027917856',
    projectId: 'khaleek-moemen',
    storageBucket: 'khaleek-moemen.firebasestorage.app',
  );
}
