import 'dart:convert';

import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';

import 'package:recipes/main.dart';
import 'package:recipes/models/meal_summary.dart';
import 'package:recipes/services/favorites_scope.dart';
import 'package:recipes/services/favorites_service.dart';
import 'package:recipes/services/meal_api_service.dart';
import 'package:recipes/services/notification_service.dart';
import 'package:recipes/services/push_notification_service.dart';

/// Shared fake TheMealDB responses so the tests never touch the network.

Map<String, dynamic> categoryJson(String id, String name, String description) =>
    {
      'idCategory': id,
      'strCategory': name,
      'strCategoryThumb': 'https://example.com/$name.png',
      'strCategoryDescription': description,
    };

Map<String, dynamic> mealSummaryJson(String id, String name) => {
  'strMeal': name,
  'strMealThumb': 'https://example.com/$id.jpg',
  'idMeal': id,
};

Map<String, dynamic> mealJson({
  String id = '52772',
  String name = 'Teriyaki Chicken Casserole',
  String category = 'Chicken',
  String area = 'Japanese',
  String? youtube = 'https://www.youtube.com/watch?v=4aZr5hZXP_s',
}) {
  final json = <String, dynamic>{
    'idMeal': id,
    'strMeal': name,
    'strCategory': category,
    'strArea': area,
    'strInstructions': 'Preheat oven to 350° F.\r\nBake 35 minutes.',
    'strMealThumb': 'https://example.com/$id.jpg',
    'strTags': 'Meat,Casserole',
    'strYoutube': youtube,
  };
  const ingredients = ['soy sauce', 'water', 'brown sugar'];
  const measures = ['3/4 cup', '1/2 cup', '1/4 cup'];
  for (var i = 1; i <= 20; i++) {
    final inList = i <= ingredients.length;
    // Mimic the real API: empty strings first, then nulls.
    json['strIngredient$i'] = inList
        ? ingredients[i - 1]
        : (i < 16 ? '' : null);
    json['strMeasure$i'] = inList ? measures[i - 1] : (i < 16 ? ' ' : null);
  }
  return json;
}

final categoriesResponse = {
  'categories': [
    categoryJson(
      '1',
      'Beef',
      'Beef is the culinary name for meat from cattle.',
    ),
    categoryJson('2', 'Chicken', 'Chicken is a type of domesticated fowl.'),
    categoryJson('3', 'Dessert', 'Dessert is a course that concludes a meal.'),
  ],
};

final chickenMealsResponse = {
  'meals': [
    mealSummaryJson('52772', 'Teriyaki Chicken Casserole'),
    mealSummaryJson('52795', 'Chicken Handi'),
    mealSummaryJson('52850', 'Chicken Couscous'),
  ],
};

/// Builds a [MealApiService] backed by a [MockClient].
///
/// [handler] receives the endpoint file name (e.g. `filter.php`) and the query
/// parameters, and returns the JSON body. Returning `null` yields a 500 error.
MealApiService fakeService(
  Object? Function(String endpoint, Map<String, String> query) handler, {
  List<Uri>? requests,
}) {
  final client = MockClient((request) async {
    requests?.add(request.url);
    final body = handler(
      request.url.pathSegments.last,
      request.url.queryParameters,
    );
    if (body == null) return http.Response('error', 500);
    return http.Response.bytes(
      utf8.encode(jsonEncode(body)),
      200,
      headers: {'content-type': 'application/json'},
    );
  });
  return MealApiService(client: client);
}

/// A fake service that answers every endpoint with sensible data.
MealApiService defaultFakeService({List<Uri>? requests}) {
  return fakeService((endpoint, query) {
    switch (endpoint) {
      case 'categories.php':
        return categoriesResponse;
      case 'filter.php':
        return query['c'] == 'Chicken' ? chickenMealsResponse : {'meals': null};
      case 'search.php':
        return {
          'meals': [
            mealJson(id: '52795', name: 'Chicken Handi', area: 'Indian'),
            mealJson(id: '99999', name: 'Chicken Fudge', category: 'Dessert'),
          ],
        };
      case 'lookup.php':
        return {
          'meals': [mealJson(id: query['i']!)],
        };
      case 'random.php':
        return {
          'meals': [
            mealJson(
              id: '53000',
              name: 'Random Pie',
              category: 'Beef',
              youtube: '',
            ),
          ],
        };
    }
    return null;
  }, requests: requests);
}

/// A [FavoritesService] backed by in-memory SharedPreferences.
Future<FavoritesService> fakeFavorites([
  List<MealSummary> initial = const [],
]) async {
  SharedPreferences.setMockInitialValues({
    FavoritesService.storageKey: [
      for (final meal in initial) jsonEncode(meal.toJson()),
    ],
  });
  return FavoritesService(await SharedPreferences.getInstance());
}

/// The whole app with a fake API and in-memory favorites.
Future<Widget> testApp({
  required MealApiService service,
  FavoritesService? favorites,
  NotificationService? notifications,
  PushNotificationService? push,
}) async {
  return MyApp(
    service: service,
    favorites: favorites ?? await fakeFavorites(),
    notifications: notifications ?? FakeNotificationService(),
    push: push ?? FakePushService(),
  );
}

/// A single screen inside a MaterialApp, with in-memory favorites.
Future<Widget> testScreen(Widget screen, {FavoritesService? favorites}) async {
  return FavoritesScope(
    favorites: favorites ?? await fakeFavorites(),
    child: MaterialApp(home: screen),
  );
}

/// An in-memory [NotificationService] that records what the app asked for.
class FakeNotificationService extends NotificationService {
  @override
  bool isSupported;
  bool permissionGranted;
  bool exactAllowed;

  @override
  bool reminderEnabled = false;
  @override
  TimeOfDay reminderTime = const TimeOfDay(hour: 9, minute: 0);

  int permissionRequests = 0;
  int exactRequests = 0;
  final List<String> shown = [];

  FakeNotificationService({
    this.isSupported = true,
    this.permissionGranted = true,
    this.exactAllowed = true,
  });

  /// Simulates the user tapping a notification.
  void simulateTap() => requestOpenRandomRecipe();

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> setDailyReminder({
    required bool enabled,
    TimeOfDay? time,
  }) async {
    reminderEnabled = enabled;
    if (time != null) reminderTime = time;
  }

  @override
  Future<bool> canScheduleExact() async => exactAllowed;

  @override
  Future<void> requestExactAlarms() async {
    exactRequests++;
    exactAllowed = true;
  }

  @override
  Future<void> showNow({required String title, required String body}) async {
    shown.add(title);
  }
}

/// An in-memory [PushNotificationService].
class FakePushService extends PushNotificationService {
  @override
  bool isAvailable;
  @override
  String? token;
  @override
  bool isSubscribedToTopic;

  FakePushService({
    this.isAvailable = true,
    this.token,
    this.isSubscribedToTopic = false,
  });

  /// Simulates FCM delivering a token and finishing the topic subscription.
  void simulateReady(String newToken) {
    token = newToken;
    isSubscribedToTopic = true;
    notifyListeners();
  }

  /// Simulates the user tapping a push notification.
  void simulateTap() => requestOpenRandomRecipe();
}
