import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/models/meal.dart';
import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/widgets/favorite_button.dart';
import 'package:recipes/widgets/meal_grid_tile.dart';

import 'test_data.dart';

Future<void> openChickenCategory(WidgetTester tester, Widget app) async {
  await tester.pumpWidget(app);
  await tester.pumpAndSettle();
  await tester.tap(find.text('Chicken'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('every meal card in the grid has a heart button', (tester) async {
    await openChickenCategory(
      tester,
      await testApp(service: defaultFakeService()),
    );

    expect(find.byType(MealGridTile), findsNWidgets(3));
    expect(find.byType(FavoriteButton), findsNWidgets(3));
    expect(find.byTooltip('Додај во омилени'), findsNWidgets(3));
  });

  testWidgets('tapping the heart on a card toggles the favorite', (
    tester,
  ) async {
    final favorites = await fakeFavorites();
    await openChickenCategory(
      tester,
      await testApp(service: defaultFakeService(), favorites: favorites),
    );

    final handiHeart = find.descendant(
      of: find.widgetWithText(MealGridTile, 'Chicken Handi'),
      matching: find.byType(FavoriteButton),
    );

    await tester.tap(handiHeart);
    await tester.pumpAndSettle();

    expect(favorites.isFavorite('52795'), isTrue);
    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.text('„Chicken Handi“ е додаден во омилени.'), findsOneWidget);

    await tester.tap(handiHeart);
    await tester.pumpAndSettle();

    expect(favorites.isFavorite('52795'), isFalse);
    expect(find.byIcon(Icons.favorite), findsNothing);
  });

  testWidgets('a saved favorite shows a filled heart on its card', (
    tester,
  ) async {
    final favorites = await fakeFavorites([
      Meal.fromJson(mealJson()).toSummary(), // Teriyaki Chicken Casserole
    ]);
    await openChickenCategory(
      tester,
      await testApp(service: defaultFakeService(), favorites: favorites),
    );

    expect(find.byIcon(Icons.favorite), findsOneWidget);
    expect(find.byTooltip('Отстрани од омилени'), findsOneWidget);
  });

  testWidgets('the recipe details app bar has a working heart', (tester) async {
    final favorites = await fakeFavorites();
    final meal = Meal.fromJson(mealJson());
    await tester.pumpWidget(
      await testScreen(
        MealDetailScreen.loaded(meal: meal),
        favorites: favorites,
      ),
    );
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Додај во омилени'));
    await tester.pumpAndSettle();

    expect(favorites.isFavorite(meal.id), isTrue);
    expect(favorites.favorites.single.name, 'Teriyaki Chicken Casserole');
    expect(find.byTooltip('Отстрани од омилени'), findsOneWidget);
  });
}
