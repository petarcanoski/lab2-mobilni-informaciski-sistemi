import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../services/favorites_scope.dart';
import '../services/meal_api_service.dart';
import '../services/notification_service.dart';
import '../services/push_notification_service.dart';
import '../widgets/category_card.dart';
import '../widgets/random_meal_button.dart';
import '../widgets/search_field.dart';
import '../widgets/status_views.dart';
import 'favorites_screen.dart';
import 'meals_screen.dart';
import 'notification_settings_screen.dart';

const String studentIndex = '233053';

/// Home screen: all food categories with a search box.
class CategoriesScreen extends StatefulWidget {
  /// Optional so tests can inject a fake service.
  final MealApiService? service;

  /// The daily reminder, configured from the 🔔 button.
  final NotificationService notifications;
  final PushNotificationService push;

  const CategoriesScreen({
    super.key,
    required this.notifications,
    required this.push,
    this.service,
  });

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen> {
  late final MealApiService _service = widget.service ?? MealApiService();
  late Future<List<Category>> _categoriesFuture;
  String _query = '';

  @override
  void initState() {
    super.initState();
    _categoriesFuture = _service.getCategories();
  }

  void _reload() {
    setState(() {
      _categoriesFuture = _service.getCategories();
    });
  }

  void _openCategory(Category category) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MealsScreen(category: category, service: _service),
      ),
    );
  }

  void _openFavorites() {
    Navigator.push(
      context,
      MaterialPageRoute(builder: (_) => FavoritesScreen(service: _service)),
    );
  }

  void _openNotificationSettings() {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => NotificationSettingsScreen(
          notifications: widget.notifications,
          push: widget.push,
        ),
      ),
    );
  }

  List<Category> _filter(List<Category> categories) {
    final query = _query.trim().toLowerCase();
    if (query.isEmpty) return categories;
    return categories
        .where((category) => category.name.toLowerCase().contains(query))
        .toList();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final favoritesCount = FavoritesScope.of(context).count;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Рецепти - $studentIndex'),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        actions: [
          IconButton(
            tooltip: 'Омилени рецепти',
            onPressed: _openFavorites,
            icon: Badge(
              isLabelVisible: favoritesCount > 0,
              label: Text('$favoritesCount'),
              child: const Icon(Icons.favorite_border),
            ),
          ),
          IconButton(
            tooltip: 'Известувања',
            onPressed: _openNotificationSettings,
            icon: const Icon(Icons.notifications_outlined),
          ),
          RandomMealButton(service: _service),
        ],
      ),
      body: Column(
        children: [
          SearchField(
            hintText: 'Пребарај категории...',
            onChanged: (value) => setState(() => _query = value),
          ),
          Expanded(
            child: FutureBuilder<List<Category>>(
              future: _categoriesFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message:
                        'Категориите не можат да се вчитаат.\n'
                        '${snapshot.error}',
                    onRetry: _reload,
                  );
                }

                final categories = _filter(snapshot.data ?? const []);
                if (categories.isEmpty) {
                  return EmptyView(
                    message: _query.trim().isEmpty
                        ? 'Нема категории.'
                        : 'Нема категории за „${_query.trim()}“.',
                  );
                }

                return RefreshIndicator(
                  onRefresh: () async {
                    _reload();
                    try {
                      await _categoriesFuture;
                    } catch (_) {
                      // The FutureBuilder already shows the error view.
                    }
                  },
                  child: ListView.builder(
                    padding: const EdgeInsets.only(top: 4, bottom: 12),
                    itemCount: categories.length,
                    itemBuilder: (context, index) {
                      final category = categories[index];
                      return CategoryCard(
                        category: category,
                        onTap: () => _openCategory(category),
                      );
                    },
                  ),
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
