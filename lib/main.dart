import 'dart:async';

import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'screens/categories_screen.dart';
import 'screens/meal_detail_screen.dart';
import 'services/favorites_scope.dart';
import 'services/favorites_service.dart';
import 'services/firebase_service.dart';
import 'services/meal_api_service.dart';
import 'services/notification_service.dart';
import 'services/push_notification_service.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  await FirebaseService.init();
  FirebasePushService.registerBackgroundHandler();

  final prefs = await SharedPreferences.getInstance();
  final favorites = FavoritesService(prefs);
  final notifications = LocalNotificationService(prefs);
  await notifications.init();
  final push = FirebasePushService(notifications);

  runApp(MyApp(favorites: favorites, notifications: notifications, push: push));

  // Not awaited: getting the FCM token needs the network and must not delay
  // the first screen. A tap that opened the app is kept until MyApp listens.
  unawaited(push.init());
}

class MyApp extends StatefulWidget {
  final FavoritesService favorites;
  final NotificationService notifications;
  final PushNotificationService push;

  /// Optional so tests can run the whole app against a fake API.
  final MealApiService? service;

  const MyApp({
    super.key,
    required this.favorites,
    required this.notifications,
    required this.push,
    this.service,
  });

  @override
  State<MyApp> createState() => _MyAppState();
}

class _MyAppState extends State<MyApp> {
  /// Lets a notification tap navigate without a BuildContext.
  final GlobalKey<NavigatorState> _navigatorKey = GlobalKey<NavigatorState>();
  late final MealApiService _service = widget.service ?? MealApiService();

  @override
  void initState() {
    super.initState();
    widget.notifications.onOpenRandomRecipe = _openRandomRecipe;
    widget.push.onOpenRandomRecipe = _openRandomRecipe;
  }

  @override
  void dispose() {
    widget.notifications.onOpenRandomRecipe = null;
    widget.push.onOpenRandomRecipe = null;
    super.dispose();
  }

  /// Opens the "recipe of the day" (a random recipe) after a tap on a local
  /// or push notification.
  void _openRandomRecipe() {
    void open() => _navigatorKey.currentState?.push(
      MaterialPageRoute(
        builder: (_) => MealDetailScreen.random(service: _service),
      ),
    );

    if (_navigatorKey.currentState != null) {
      open();
    } else {
      // The tap launched the app and the navigator isn't built yet.
      WidgetsBinding.instance.addPostFrameCallback((_) => open());
    }
  }

  @override
  Widget build(BuildContext context) {
    return FavoritesScope(
      favorites: widget.favorites,
      child: MaterialApp(
        title: 'Рецепти',
        navigatorKey: _navigatorKey,
        debugShowCheckedModeBanner: false,
        theme: ThemeData(colorScheme: .fromSeed(seedColor: Colors.deepOrange)),
        home: CategoriesScreen(
          service: _service,
          notifications: widget.notifications,
          push: widget.push,
        ),
      ),
    );
  }
}
