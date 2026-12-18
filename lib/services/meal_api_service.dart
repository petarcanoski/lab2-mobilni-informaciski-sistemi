import 'dart:convert';

import 'package:http/http.dart' as http;

import '../models/category.dart';
import '../models/meal.dart';
import '../models/meal_summary.dart';

/// Thrown when TheMealDB cannot be reached or returns something unexpected.
class MealApiException implements Exception {
  final String message;

  const MealApiException(this.message);

  @override
  String toString() => message;
}

/// Thin wrapper around the TheMealDB REST API
/// (https://www.themealdb.com/api.php).
class MealApiService {
  static const String baseUrl = 'https://www.themealdb.com/api/json/v1/1';

  final http.Client _client;

  /// [client] can be replaced in tests (e.g. with `MockClient`).
  MealApiService({http.Client? client}) : _client = client ?? http.Client();

  /// `categories.php` – all food categories.
  Future<List<Category>> getCategories() async {
    final json = await _get('categories.php');
    return _list(json['categories']).map(Category.fromJson).toList();
  }

  /// `filter.php?c={category}` – short info for every meal in a category.
  Future<List<MealSummary>> getMealsByCategory(String category) async {
    final json = await _get('filter.php', {'c': category});
    return _list(json['meals']).map(MealSummary.fromJson).toList();
  }

  /// `search.php?s={query}` – full recipes whose name matches [query].
  /// Returns an empty list when nothing matches.
  Future<List<Meal>> searchMeals(String query) async {
    final json = await _get('search.php', {'s': query});
    return _list(json['meals']).map(Meal.fromJson).toList();
  }

  /// `lookup.php?i={id}` – the full recipe for one meal.
  Future<Meal> getMealById(String id) async {
    final json = await _get('lookup.php', {'i': id});
    final meals = _list(json['meals']);
    if (meals.isEmpty) {
      throw MealApiException('Рецептот со ID $id не е пронајден.');
    }
    return Meal.fromJson(meals.first);
  }

  /// `random.php` – one random full recipe.
  Future<Meal> getRandomMeal() async {
    final json = await _get('random.php');
    final meals = _list(json['meals']);
    if (meals.isEmpty) {
      throw const MealApiException('Не е добиен случаен рецепт.');
    }
    return Meal.fromJson(meals.first);
  }

  Future<Map<String, dynamic>> _get(
    String endpoint, [
    Map<String, String>? query,
  ]) async {
    final uri = Uri.parse('$baseUrl/$endpoint').replace(queryParameters: query);

    final http.Response response;
    try {
      response = await _client.get(uri);
    } catch (_) {
      throw const MealApiException(
        'Нема врска со серверот. Проверете ја интернет конекцијата.',
      );
    }

    if (response.statusCode != 200) {
      throw MealApiException(
        'Серверот врати грешка (код ${response.statusCode}).',
      );
    }

    try {
      // Decode bytes as UTF-8 explicitly so characters like "°" and "½" survive.
      final decoded = jsonDecode(utf8.decode(response.bodyBytes));
      return decoded as Map<String, dynamic>;
    } catch (_) {
      throw const MealApiException('Неочекуван одговор од серверот.');
    }
  }

  /// The API returns `null` instead of an empty list when there are no results.
  static List<Map<String, dynamic>> _list(Object? value) {
    if (value is! List) return const [];
    return value.whereType<Map<String, dynamic>>().toList();
  }
}
