import 'dart:async';

// Only `Firebase`: firebase_core also has a class named FirebaseService.
import 'package:firebase_core/firebase_core.dart' show Firebase;
import 'package:firebase_messaging/firebase_messaging.dart';
import 'package:flutter/foundation.dart';

import '../firebase_options.dart';
import 'firebase_service.dart';
import 'notification_service.dart';

/// Handles push messages that arrive while the app is in the background or
/// closed. Android shows "notification" messages by itself, so this only has
/// to make Firebase available and log the message.
///
/// Must be a top-level function; the pragma keeps it in release builds.
@pragma('vm:entry-point')
Future<void> firebaseMessagingBackgroundHandler(RemoteMessage message) async {
  await Firebase.initializeApp(options: DefaultFirebaseOptions.currentPlatform);
  debugPrint('FCM: background message ${message.messageId}');
}

/// Push notifications through Firebase Cloud Messaging (FCM).
///
/// Abstract so that tests can use a fake instead of Firebase.
abstract class PushNotificationService extends ChangeNotifier
    with OpensRandomRecipe {
  /// Every device subscribes to this topic, so one message sent from the
  /// Firebase console reaches all users.
  static const String topic = 'daily_recipe';

  /// Whether FCM is set up on this device (Firebase connected).
  bool get isAvailable;

  /// This device's FCM registration token (for sending a test message to one
  /// device), or `null` while it is not known.
  String? get token;

  /// Whether the device is subscribed to [topic].
  bool get isSubscribedToTopic;
}

/// [PushNotificationService] backed by `firebase_messaging`.
class FirebasePushService extends PushNotificationService {
  /// Shows push messages that arrive while the app is open (Android does not
  /// display those by itself).
  final NotificationService _local;

  String? _token;
  bool _subscribed = false;
  final List<StreamSubscription<Object?>> _subscriptions = [];

  FirebasePushService(this._local);

  @override
  bool get isAvailable => FirebaseService.isInitialized;

  @override
  String? get token => _token;

  @override
  bool get isSubscribedToTopic => _subscribed;

  /// Registers [firebaseMessagingBackgroundHandler]. Call before `runApp`.
  static void registerBackgroundHandler() {
    if (!FirebaseService.isInitialized) return;
    FirebaseMessaging.onBackgroundMessage(firebaseMessagingBackgroundHandler);
  }

  /// Asks for permission, gets the token, subscribes to [topic] and listens
  /// for messages. Never throws; failures are logged.
  Future<void> init() async {
    if (!isAvailable) return;
    final messaging = FirebaseMessaging.instance;

    try {
      // A push that opened the app from the terminated state.
      final initial = await messaging.getInitialMessage();
      if (initial != null) requestOpenRandomRecipe();

      _subscriptions
        ..add(FirebaseMessaging.onMessageOpenedApp.listen(_onOpened))
        ..add(FirebaseMessaging.onMessage.listen(_onForegroundMessage))
        // The registration token is what the Firebase console's "Send test
        // message" asks for. firebase_messaging 17 deprecates it in favour
        // of FID registration (register()/onRegistered), but that is opt-in
        // and turns the token API off, so the token API is kept here.
        // ignore: deprecated_member_use
        ..add(messaging.onTokenRefresh.listen(_setToken));

      await messaging.requestPermission();
      // ignore: deprecated_member_use
      _setToken(await messaging.getToken());

      await messaging.subscribeToTopic(PushNotificationService.topic);
      _subscribed = true;
      notifyListeners();
      debugPrint('FCM: subscribed to "${PushNotificationService.topic}"');
    } catch (error, stackTrace) {
      debugPrint('FCM: init failed: $error\n$stackTrace');
    }
  }

  void _setToken(String? token) {
    _token = token;
    notifyListeners();
    // Printed so it can be copied from `flutter run` / logcat as well.
    debugPrint('FCM token: $token');
  }

  void _onOpened(RemoteMessage message) => requestOpenRandomRecipe();

  void _onForegroundMessage(RemoteMessage message) {
    final notification = message.notification;
    _local.showNow(
      title: notification?.title ?? LocalNotificationService.reminderTitle,
      body: notification?.body ?? LocalNotificationService.reminderBody,
    );
  }

  @override
  void dispose() {
    for (final subscription in _subscriptions) {
      subscription.cancel();
    }
    super.dispose();
  }
}
