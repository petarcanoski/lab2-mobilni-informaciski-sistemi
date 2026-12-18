/// A food category from `categories.php`.
class Category {
  final String id;
  final String name;
  final String thumbnailUrl;
  final String description;

  const Category({
    required this.id,
    required this.name,
    required this.thumbnailUrl,
    required this.description,
  });

  factory Category.fromJson(Map<String, dynamic> json) {
    return Category(
      id: json['idCategory'] as String? ?? '',
      name: json['strCategory'] as String? ?? '',
      thumbnailUrl: json['strCategoryThumb'] as String? ?? '',
      description: (json['strCategoryDescription'] as String? ?? '').trim(),
    );
  }
}
