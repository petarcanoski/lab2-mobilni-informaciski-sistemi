/// A short meal entry (id, name, image), as returned by `filter.php`.
class MealSummary {
  final String id;
  final String name;
  final String thumbnailUrl;

  const MealSummary({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
  });

  factory MealSummary.fromJson(Map<String, dynamic> json) {
    return MealSummary(
      id: json['idMeal'] as String? ?? '',
      name: json['strMeal'] as String? ?? '',
      thumbnailUrl: json['strMealThumb'] as String? ?? '',
    );
  }

  /// Same keys as the API, so [MealSummary.fromJson] can read it back.
  Map<String, dynamic> toJson() => {
    'idMeal': id,
    'strMeal': name,
    'strMealThumb': thumbnailUrl,
  };
}
