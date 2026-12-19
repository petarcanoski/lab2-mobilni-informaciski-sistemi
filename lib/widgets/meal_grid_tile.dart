import 'package:material_ui/material_ui.dart';

import '../models/meal_summary.dart';
import 'favorite_button.dart';
import 'network_thumbnail.dart';

/// A grid tile with a meal's image, name and a favorite (heart) button.
class MealGridTile extends StatelessWidget {
  final MealSummary meal;
  final VoidCallback? onTap;

  /// Passed to the heart button; see [FavoriteButton.onToggled].
  final ValueChanged<bool>? onFavoriteToggled;

  const MealGridTile({
    super.key,
    required this.meal,
    this.onTap,
    this.onFavoriteToggled,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Card(
      margin: EdgeInsets.zero,
      clipBehavior: Clip.antiAlias,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: InkWell(
        onTap: onTap,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Expanded(
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'meal-image-${meal.id}',
                    child: NetworkThumbnail(url: meal.thumbnailUrl),
                  ),
                  Positioned(
                    top: 6,
                    right: 6,
                    child: FavoriteButton(
                      meal: meal,
                      overlay: true,
                      onToggled: onFavoriteToggled,
                    ),
                  ),
                ],
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(10, 8, 10, 10),
              child: SizedBox(
                // Room for two lines, so every tile has the same height.
                height: 40,
                child: Text(
                  meal.name,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.bodyMedium?.copyWith(
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
