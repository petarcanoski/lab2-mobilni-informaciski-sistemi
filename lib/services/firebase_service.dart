import 'package:firebase_core/firebase_core.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';

/// Connects the app to the Firebase project `recipes-233053`.
///
/// Firebase is configured for Android only (see `firebase_options.dart`), so on
/// other platforms (e.g. Linux desktop) it is skipped and the rest of the app
/// keeps working.
class FirebaseService {
  FirebaseService._();

  static bool _initialized = false;

  /// Whether this platform has a Firebase configuration.
  static bool get isSupported =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  /// Whether [init] connected to Firebase successfully.
  static bool get isInitialized => _initialized;

  /// Initializes Firebase. Never throws: a failure is logged and the app
  /// starts without Firebase features.
  static Future<bool> init() async {
    if (_initialized || !isSupported) return _initialized;
    try {
      await Firebase.initializeApp(
        options: DefaultFirebaseOptions.currentPlatform,
      );
      _initialized = true;
      debugPrint('Firebase: connected to ${Firebase.app().options.projectId}');
    } catch (error, stackTrace) {
      debugPrint('Firebase: initialization failed: $error\n$stackTrace');
    }
    return _initialized;
  }
}
