import 'dart:async';

import 'package:material_ui/material_ui.dart';

import '../models/category.dart';
import '../models/meal_summary.dart';
import '../services/meal_api_service.dart';
import '../widgets/meal_grid_tile.dart';
import '../widgets/random_meal_button.dart';
import '../widgets/search_field.dart';
import '../widgets/status_views.dart';
import 'meal_detail_screen.dart';

/// All meals of one category in a grid, with a search box.
class MealsScreen extends StatefulWidget {
  final Category category;
  final MealApiService service;

  const MealsScreen({super.key, required this.category, required this.service});

  @override
  State<MealsScreen> createState() => _MealsScreenState();
}

class _MealsScreenState extends State<MealsScreen> {
  static const Duration _searchDelay = Duration(milliseconds: 400);

  late Future<List<MealSummary>> _mealsFuture;
  List<MealSummary>? _categoryMeals; // cached filter.php result
  Timer? _debounce;
  String _query = '';

  String get _categoryName => widget.category.name;

  @override
  void initState() {
    super.initState();
    _mealsFuture = _loadCategoryMeals();
  }

  @override
  void dispose() {
    _debounce?.cancel();
    super.dispose();
  }

  /// `filter.php?c=` – fetched once and reused when the search is cleared.
  Future<List<MealSummary>> _loadCategoryMeals() async {
    final cached = _categoryMeals;
    if (cached != null) return cached;

    final meals = await widget.service.getMealsByCategory(_categoryName);
    _categoryMeals = meals;
    return meals;
  }

  /// `search.php?s=` searches every meal, so keep only this category's results.
  Future<List<MealSummary>> _searchInCategory(String query) async {
    final results = await widget.service.searchMeals(query);
    return results
        .where(
          (meal) => meal.category.toLowerCase() == _categoryName.toLowerCase(),
        )
        .map((meal) => meal.toSummary())
        .toList();
  }

  void _onSearchChanged(String value) {
    _debounce?.cancel();
    _debounce = Timer(_searchDelay, () {
      final query = value.trim();
      setState(() {
        _query = query;
        _mealsFuture = query.isEmpty
            ? _loadCategoryMeals()
            : _searchInCategory(query);
      });
    });
  }

  void _openMeal(MealSummary meal) {
    Navigator.push(
      context,
      MaterialPageRoute(
        builder: (_) => MealDetailScreen(
          mealId: meal.id,
          service: widget.service,
          preview: meal,
        ),
      ),
    );
  }

  void _reload() {
    setState(() {
      _mealsFuture = _query.isEmpty
          ? _loadCategoryMeals()
          : _searchInCategory(_query);
    });
  }

  @override
  Widget build(BuildContext context) {
    final colorScheme = Theme.of(context).colorScheme;

    return Scaffold(
      appBar: AppBar(
        title: Text(_categoryName),
        backgroundColor: colorScheme.primary,
        foregroundColor: colorScheme.onPrimary,
        actions: [RandomMealButton(service: widget.service)],
      ),
      body: Column(
        children: [
          SearchField(
            hintText: 'Пребарај јадења во $_categoryName...',
            onChanged: _onSearchChanged,
          ),
          Expanded(
            child: FutureBuilder<List<MealSummary>>(
              future: _mealsFuture,
              builder: (context, snapshot) {
                if (snapshot.connectionState != ConnectionState.done) {
                  return const LoadingView();
                }
                if (snapshot.hasError) {
                  return ErrorView(
                    message:
                        'Јадењата не можат да се вчитаат.\n${snapshot.error}',
                    onRetry: _reload,
                  );
                }

                final meals = snapshot.data ?? const [];
                if (meals.isEmpty) {
                  return EmptyView(
                    message: _query.isEmpty
                        ? 'Нема јадења во категоријата $_categoryName.'
                        : 'Нема јадења за „$_query“ во категоријата '
                              '$_categoryName.',
                  );
                }

                return GridView.builder(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 16),
                  gridDelegate: const SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 220,
                    mainAxisSpacing: 12,
                    crossAxisSpacing: 12,
                    childAspectRatio: 0.78,
                  ),
                  itemCount: meals.length,
                  itemBuilder: (context, index) {
                    final meal = meals[index];
                    return MealGridTile(
                      meal: meal,
                      onTap: () => _openMeal(meal),
                    );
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
