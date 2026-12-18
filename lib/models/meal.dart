import 'ingredient.dart';
import 'meal_summary.dart';

/// A full recipe, as returned by `lookup.php`, `search.php` and `random.php`.
class Meal {
  /// TheMealDB stores ingredients in flat fields strIngredient1..20.
  static const int maxIngredients = 20;

  final String id;
  final String name;
  final String thumbnailUrl;
  final String category;
  final String area;
  final String instructions;
  final List<Ingredient> ingredients;
  final List<String> tags;

  /// `null` when the recipe has no YouTube video.
  final String? youtubeUrl;

  const Meal({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
    required this.category,
    required this.area,
    required this.instructions,
    required this.ingredients,
    this.tags = const [],
    this.youtubeUrl,
  });

  factory Meal.fromJson(Map<String, dynamic> json) {
    final ingredients = <Ingredient>[];
    for (var i = 1; i <= maxIngredients; i++) {
      final name = _clean(json['strIngredient$i']);
      if (name.isEmpty) continue;
      ingredients.add(
        Ingredient(name: name, measure: _clean(json['strMeasure$i'])),
      );
    }

    final youtube = _clean(json['strYoutube']);
    final tags = _clean(json['strTags'])
        .split(',')
        .map((tag) => tag.trim())
        .where((tag) => tag.isNotEmpty)
        .toList();

    return Meal(
      id: _clean(json['idMeal']),
      name: _clean(json['strMeal']),
      thumbnailUrl: _clean(json['strMealThumb']),
      category: _clean(json['strCategory']),
      area: _clean(json['strArea']),
      instructions: _clean(json['strInstructions']).replaceAll('\r\n', '\n'),
      ingredients: ingredients,
      tags: tags,
      youtubeUrl: youtube.isEmpty ? null : youtube,
    );
  }

  bool get hasYoutube => youtubeUrl != null;

  MealSummary toSummary() =>
      MealSummary(id: id, name: name, thumbnailUrl: thumbnailUrl);

  static String _clean(Object? value) => (value as String? ?? '').trim();
}
