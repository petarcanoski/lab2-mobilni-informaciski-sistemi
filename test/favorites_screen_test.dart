import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/models/meal_summary.dart';
import 'package:recipes/screens/favorites_screen.dart';
import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/services/favorites_service.dart';
import 'package:recipes/widgets/favorite_button.dart';
import 'package:recipes/widgets/meal_grid_tile.dart';

import 'test_data.dart';

const handi = MealSummary(
  id: '52795',
  name: 'Chicken Handi',
  thumbnailUrl: 'https://example.com/52795.jpg',
);
const couscous = MealSummary(
  id: '52850',
  name: 'Chicken Couscous',
  thumbnailUrl: 'https://example.com/52850.jpg',
);

Future<void> openFavorites(
  WidgetTester tester,
  FavoritesService favorites,
) async {
  await tester.pumpWidget(
    await testApp(service: defaultFakeService(), favorites: favorites),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Омилени рецепти'));
  await tester.pumpAndSettle();
}

Finder heartOf(String mealName) => find.descendant(
  of: find.widgetWithText(MealGridTile, mealName),
  matching: find.byType(FavoriteButton),
);

void main() {
  testWidgets('home AppBar shows the number of favorites in a badge', (
    tester,
  ) async {
    await tester.pumpWidget(
      await testApp(
        service: defaultFakeService(),
        favorites: await fakeFavorites([couscous, handi]),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(Badge), findsOneWidget);
    expect(find.text('2'), findsOneWidget);
  });

  testWidgets('shows an empty message when there are no favorites', (
    tester,
  ) async {
    await openFavorites(tester, await fakeFavorites());

    expect(find.byType(FavoritesScreen), findsOneWidget);
    expect(
      find.textContaining('Сè уште немате омилени рецепти'),
      findsOneWidget,
    );
    expect(find.byTooltip('Избриши ги сите'), findsNothing);
  });

  testWidgets('lists favorites and opens a recipe on tap', (tester) async {
    await openFavorites(tester, await fakeFavorites([couscous, handi]));

    expect(find.text('Зачувани рецепти: 2'), findsOneWidget);
    expect(find.byType(MealGridTile), findsNWidgets(2));

    await tester.tap(find.text('Chicken Handi'));
    await tester.pumpAndSettle();

    expect(find.byType(MealDetailScreen), findsOneWidget);
  });

  testWidgets('removing a favorite can be undone', (tester) async {
    final favorites = await fakeFavorites([couscous, handi]);
    await openFavorites(tester, favorites);

    await tester.tap(heartOf('Chicken Couscous'));
    await tester.pumpAndSettle();

    expect(find.byType(MealGridTile), findsOneWidget);
    expect(favorites.isFavorite(couscous.id), isFalse);
    expect(
      find.text('„Chicken Couscous“ е отстранет од омилени.'),
      findsOneWidget,
    );

    await tester.tap(find.text('Врати'));
    await tester.pumpAndSettle();

    expect(find.byType(MealGridTile), findsNWidgets(2));
    // Back in its original (first) place.
    expect(favorites.favorites.map((m) => m.id), [couscous.id, handi.id]);
  });

  testWidgets('"clear all" asks for confirmation first', (tester) async {
    final favorites = await fakeFavorites([couscous, handi]);
    await openFavorites(tester, favorites);

    await tester.tap(find.byTooltip('Избриши ги сите'));
    await tester.pumpAndSettle();
    expect(find.text('Избриши ги сите омилени?'), findsOneWidget);

    await tester.tap(find.text('Откажи'));
    await tester.pumpAndSettle();
    expect(favorites.count, 2);

    await tester.tap(find.byTooltip('Избриши ги сите'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Избриши'));
    await tester.pumpAndSettle();

    expect(favorites.count, 0);
    expect(
      find.textContaining('Сè уште немате омилени рецепти'),
      findsOneWidget,
    );
  });

  testWidgets('the badge updates after returning from favorites', (
    tester,
  ) async {
    final favorites = await fakeFavorites([couscous, handi]);
    await openFavorites(tester, favorites);

    await tester.tap(heartOf('Chicken Handi'));
    await tester.pumpAndSettle();
    await tester.pageBack();
    await tester.pumpAndSettle();

    expect(find.text('1'), findsOneWidget);
  });
}
