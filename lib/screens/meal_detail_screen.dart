import 'package:material_ui/material_ui.dart';

import '../models/meal.dart';
import '../models/meal_summary.dart';
import '../services/meal_api_service.dart';
import '../widgets/ingredient_list.dart';
import '../widgets/network_thumbnail.dart';
import '../widgets/status_views.dart';
import '../widgets/youtube_button.dart';

/// Full recipe: image, name, ingredients, instructions and YouTube link.
class MealDetailScreen extends StatefulWidget {
  final String mealId;

  /// Used to fetch the recipe via `lookup.php` (null when [meal] is given).
  final MealApiService? service;

  /// An already fetched recipe (e.g. from `random.php`) – shown directly.
  final Meal? meal;

  /// Name and image known from the grid, shown while the recipe loads.
  final MealSummary? preview;

  /// Opens a meal by id and loads its details with `lookup.php`.
  const MealDetailScreen({
    super.key,
    required this.mealId,
    required MealApiService this.service,
    this.preview,
  }) : meal = null;

  /// Shows a recipe that has already been loaded.
  MealDetailScreen.loaded({super.key, required Meal this.meal})
    : mealId = meal.id,
      service = null,
      preview = meal.toSummary();

  @override
  State<MealDetailScreen> createState() => _MealDetailScreenState();
}

class _MealDetailScreenState extends State<MealDetailScreen> {
  Future<Meal>? _mealFuture;

  @override
  void initState() {
    super.initState();
    if (widget.meal == null) _load();
  }

  void _load() {
    _mealFuture = widget.service!.getMealById(widget.mealId);
  }

  @override
  Widget build(BuildContext context) {
    final meal = widget.meal;
    if (meal != null) return _buildPage(meal: meal);

    return FutureBuilder<Meal>(
      future: _mealFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState != ConnectionState.done) {
          return _buildPage(body: const LoadingView());
        }
        if (snapshot.hasError) {
          return _buildPage(
            body: ErrorView(
              message: 'Рецептот не може да се вчита.\n${snapshot.error}',
              onRetry: () => setState(_load),
            ),
          );
        }
        return _buildPage(meal: snapshot.data);
      },
    );
  }

  /// The page layout: a collapsing image header plus either the recipe
  /// ([meal]) or a placeholder [body] (loading / error).
  Widget _buildPage({Meal? meal, Widget? body}) {
    final colorScheme = Theme.of(context).colorScheme;
    final imageUrl = meal?.thumbnailUrl ?? widget.preview?.thumbnailUrl ?? '';
    final name = meal?.name ?? widget.preview?.name ?? '';

    return Scaffold(
      body: CustomScrollView(
        slivers: [
          SliverAppBar(
            pinned: true,
            expandedHeight: 300,
            backgroundColor: colorScheme.primary,
            foregroundColor: colorScheme.onPrimary,
            title: Text(name, maxLines: 1, overflow: TextOverflow.ellipsis),
            flexibleSpace: FlexibleSpaceBar(
              background: Stack(
                fit: StackFit.expand,
                children: [
                  Hero(
                    tag: 'meal-image-${widget.mealId}',
                    child: NetworkThumbnail(url: imageUrl),
                  ),
                  // Darken the top so the back button and title stay readable.
                  const DecoratedBox(
                    decoration: BoxDecoration(
                      gradient: LinearGradient(
                        begin: Alignment.topCenter,
                        end: Alignment.center,
                        colors: [Color(0x99000000), Color(0x00000000)],
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
          if (meal != null)
            SliverToBoxAdapter(child: _MealDetails(meal: meal))
          else
            SliverFillRemaining(hasScrollBody: false, child: body),
        ],
      ),
    );
  }
}

class _MealDetails extends StatelessWidget {
  final Meal meal;

  const _MealDetails({required this.meal});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final paragraphs = meal.instructions
        .split('\n')
        .map((line) => line.trim())
        .where((line) => line.isNotEmpty)
        .toList();

    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 20, 16, 32),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              meal.name,
              style: theme.textTheme.headlineSmall?.copyWith(
                fontWeight: FontWeight.bold,
              ),
            ),
            const SizedBox(height: 12),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                if (meal.category.isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.restaurant_menu, size: 18),
                    label: Text(meal.category),
                  ),
                if (meal.area.isNotEmpty)
                  Chip(
                    avatar: const Icon(Icons.public, size: 18),
                    label: Text(meal.area),
                  ),
                for (final tag in meal.tags) Chip(label: Text('#$tag')),
              ],
            ),
            if (meal.youtubeUrl case final url?) ...[
              const SizedBox(height: 16),
              YoutubeButton(url: url),
            ],
            const SizedBox(height: 24),
            _SectionTitle(
              icon: Icons.shopping_basket_outlined,
              title: 'Состојки (${meal.ingredients.length})',
            ),
            const SizedBox(height: 8),
            IngredientList(ingredients: meal.ingredients),
            const SizedBox(height: 24),
            const _SectionTitle(
              icon: Icons.menu_book_outlined,
              title: 'Упатство за подготовка',
            ),
            const SizedBox(height: 8),
            for (final paragraph in paragraphs)
              Padding(
                padding: const EdgeInsets.only(bottom: 10),
                child: Text(
                  paragraph,
                  style: theme.textTheme.bodyLarge?.copyWith(height: 1.45),
                ),
              ),
            if (paragraphs.isEmpty) const Text('Нема упатство за овој рецепт.'),
          ],
        ),
      ),
    );
  }
}

class _SectionTitle extends StatelessWidget {
  final IconData icon;
  final String title;

  const _SectionTitle({required this.icon, required this.title});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);

    return Row(
      children: [
        Icon(icon, color: theme.colorScheme.primary),
        const SizedBox(width: 8),
        Text(
          title,
          style: theme.textTheme.titleLarge?.copyWith(
            fontWeight: FontWeight.bold,
          ),
        ),
      ],
    );
  }
}
