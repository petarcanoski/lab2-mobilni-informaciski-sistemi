import 'package:material_ui/material_ui.dart';

import '../models/meal_summary.dart';
import '../services/favorites_scope.dart';

/// A heart that adds a meal to / removes it from the favorites.
class FavoriteButton extends StatelessWidget {
  final MealSummary meal;

  /// `true` draws the heart on a dark round background, for use on images
  /// (recipe cards). `false` draws a plain icon, for app bars.
  final bool overlay;

  /// Called after toggling with the new state. When `null`, a short SnackBar
  /// confirms the change.
  final ValueChanged<bool>? onToggled;

  const FavoriteButton({
    super.key,
    required this.meal,
    this.overlay = false,
    this.onToggled,
  });

  Future<void> _toggle(BuildContext context) async {
    final favorites = FavoritesScope.of(context);
    final messenger = ScaffoldMessenger.maybeOf(context);

    final isFavorite = await favorites.toggle(meal);

    if (onToggled != null) {
      onToggled!(isFavorite);
      return;
    }
    messenger
      ?..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(milliseconds: 1500),
          content: Text(
            isFavorite
                ? '„${meal.name}“ е додаден во омилени.'
                : '„${meal.name}“ е отстранет од омилени.',
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final isFavorite = FavoritesScope.of(context).isFavorite(meal.id);
    final heartColor = overlay
        ? (isFavorite ? Colors.redAccent : Colors.white)
        : null; // plain: inherit the app bar's foreground color

    final button = IconButton(
      tooltip: isFavorite ? 'Отстрани од омилени' : 'Додај во омилени',
      visualDensity: overlay ? VisualDensity.compact : null,
      iconSize: overlay ? 22 : null,
      onPressed: () => _toggle(context),
      icon: AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, animation) =>
            ScaleTransition(scale: animation, child: child),
        child: Icon(
          isFavorite ? Icons.favorite : Icons.favorite_border,
          key: ValueKey(isFavorite),
          color: heartColor,
        ),
      ),
    );

    if (!overlay) return button;

    return Material(
      color: Colors.black.withValues(alpha: 0.45),
      shape: const CircleBorder(),
      clipBehavior: Clip.antiAlias,
      child: button,
    );
  }
}
