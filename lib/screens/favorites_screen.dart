import 'package:material_ui/material_ui.dart';

import '../models/meal_summary.dart';
import '../services/favorites_scope.dart';
import '../services/favorites_service.dart';
import '../services/meal_api_service.dart';
import '../widgets/meal_grid_tile.dart';
import '../widgets/status_views.dart';
import 'meal_detail_screen.dart';

/// The user's favorite recipes: view them, open them, remove them.
class FavoritesScreen extends StatelessWidget {
  final MealApiService service;

  const FavoritesScreen({super.key, required this.service});

  void _openMeal(BuildContext context, MealSummary meal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) =>
            MealDetailScreen(mealId: meal.id, service: service, preview: meal),
      ),
    );
  }

  /// Shown after a heart on this screen removed a meal; offers "undo".
  ///
  /// Takes the messenger and service instead of a context, because the
  /// removed tile's context is already gone when this runs.
  void _showUndo(
    ScaffoldMessengerState messenger,
    FavoritesService favorites,
    MealSummary meal,
    int index,
  ) {
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('„${meal.name}“ е отстранет од омилени.'),
          action: SnackBarAction(
            label: 'Врати',
            onPressed: () => favorites.restore(meal, index),
          ),
        ),
      );
  }

  Future<void> _confirmClearAll(BuildContext context) async {
    final favorites = FavoritesScope.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (dialogContext) => AlertDialog(
        icon: const Icon(Icons.delete_sweep_outlined),
        title: const Text('Избриши ги сите омилени?'),
        content: Text(
          'Ќе се отстранат сите ${favorites.count} омилени рецепти.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(dialogContext, false),
            child: const Text('Откажи'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(dialogContext, true),
            child: const Text('Избриши'),
          ),
        ],
      ),
    );
    if (confirmed == true) await favorites.clear();
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;
    final favorites = FavoritesScope.of(context);
    final messenger = ScaffoldMessenger.of(context);
    final meals = favorites.favorites;

    return Scaffold(
      appBar: AppBar(
        title: const Text('Омилени рецепти'),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        actions: [
          if (meals.isNotEmpty)
            IconButton(
              tooltip: 'Избриши ги сите',
              icon: const Icon(Icons.delete_sweep_outlined),
              onPressed: () => _confirmClearAll(context),
            ),
        ],
      ),
      body: meals.isEmpty
          ? const EmptyView(
              icon: Icons.favorite_border,
              message:
                  'Сè уште немате омилени рецепти.\n'
                  'Допрете ♡ на некој рецепт за да го зачувате тука.',
            )
          : Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 0),
                  child: Text(
                    'Зачувани рецепти: ${meals.length}',
                    style: Theme.of(context).textTheme.titleSmall
                        ?.copyWith(color: colorScheme.onSurfaceVariant),
                  ),
                ),
                Expanded(
                  child: GridView.builder(
                    padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                    gridDelegate:
                        const SliverGridDelegateWithMaxCrossAxisExtent(
                          maxCrossAxisExtent: 220,
                          mainAxisSpacing: 12,
                          crossAxisSpacing: 12,
                          childAspectRatio: 0.78,
                        ),
                    itemCount: meals.length,
                    itemBuilder: (_, index) {
                      final meal = meals[index];
                      return MealGridTile(
                        key: ValueKey(meal.id),
                        meal: meal,
                        onTap: () => _openMeal(context, meal),
                        onFavoriteToggled: (isFavorite) {
                          if (!isFavorite) {
                            _showUndo(messenger, favorites, meal, index);
                          }
                        },
                      );
                    },
                  ),
                ),
              ],
            ),
    );
  }
}
