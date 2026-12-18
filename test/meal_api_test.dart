import 'package:flutter_test/flutter_test.dart';

import 'package:recipes/models/category.dart';
import 'package:recipes/models/meal.dart';
import 'package:recipes/services/meal_api_service.dart';

import 'test_data.dart';

void main() {
  group('Models', () {
    test('Category.fromJson reads all fields', () {
      final category = Category.fromJson(
        categoryJson('2', 'Chicken', '  Chicken is a fowl.  '),
      );

      expect(category.id, '2');
      expect(category.name, 'Chicken');
      expect(category.thumbnailUrl, 'https://example.com/Chicken.png');
      expect(category.description, 'Chicken is a fowl.');
    });

    test('Meal.fromJson collects only non-empty ingredients with measures', () {
      final meal = Meal.fromJson(mealJson());

      expect(meal.ingredients.map((i) => i.name), [
        'soy sauce',
        'water',
        'brown sugar',
      ]);
      expect(meal.ingredients.map((i) => i.measure), [
        '3/4 cup',
        '1/2 cup',
        '1/4 cup',
      ]);
    });

    test('Meal.fromJson reads details, tags and normalises line breaks', () {
      final meal = Meal.fromJson(mealJson());

      expect(meal.name, 'Teriyaki Chicken Casserole');
      expect(meal.category, 'Chicken');
      expect(meal.area, 'Japanese');
      expect(meal.tags, ['Meat', 'Casserole']);
      expect(meal.instructions, 'Preheat oven to 350° F.\nBake 35 minutes.');
      expect(meal.hasYoutube, isTrue);
    });

    test('Meal.fromJson treats an empty or missing YouTube link as none', () {
      expect(Meal.fromJson(mealJson(youtube: '')).youtubeUrl, isNull);
      expect(Meal.fromJson(mealJson(youtube: null)).hasYoutube, isFalse);
    });

    test('Meal.toSummary keeps id, name and image', () {
      final summary = Meal.fromJson(mealJson()).toSummary();

      expect(summary.id, '52772');
      expect(summary.name, 'Teriyaki Chicken Casserole');
      expect(summary.thumbnailUrl, 'https://example.com/52772.jpg');
    });
  });

  group('MealApiService', () {
    test('calls the right endpoints with the right parameters', () async {
      final requests = <Uri>[];
      final service = defaultFakeService(requests: requests);

      await service.getCategories();
      await service.getMealsByCategory('Chicken');
      await service.searchMeals('chicken soup');
      await service.getMealById('52772');
      await service.getRandomMeal();

      expect(requests.map((uri) => uri.path.split('/').last), [
        'categories.php',
        'filter.php',
        'search.php',
        'lookup.php',
        'random.php',
      ]);
      expect(requests[1].queryParameters, {'c': 'Chicken'});
      expect(requests[2].queryParameters, {'s': 'chicken soup'});
      expect(requests[3].queryParameters, {'i': '52772'});
      expect(requests.first.host, 'www.themealdb.com');
    });

    test('parses categories and meals by category', () async {
      final service = defaultFakeService();

      final categories = await service.getCategories();
      final meals = await service.getMealsByCategory('Chicken');

      expect(categories.map((c) => c.name), ['Beef', 'Chicken', 'Dessert']);
      expect(meals.map((m) => m.name), contains('Chicken Handi'));
    });

    test('returns an empty list when the API answers "meals": null', () async {
      final service = defaultFakeService();

      expect(await service.getMealsByCategory('Unknown'), isEmpty);
      final noResults = fakeService((_, _) => {'meals': null});
      expect(await noResults.searchMeals('zzz'), isEmpty);
    });

    test('throws MealApiException when a meal is not found', () async {
      final service = fakeService((_, _) => {'meals': null});

      expect(service.getMealById('1'), throwsA(isA<MealApiException>()));
    });

    test('throws MealApiException on a server error', () async {
      final service = fakeService((_, _) => null);

      expect(service.getCategories(), throwsA(isA<MealApiException>()));
    });
  });
}
