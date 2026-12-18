import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/main.dart';
import 'package:recipes/screens/meals_screen.dart';
import 'package:recipes/widgets/meal_grid_tile.dart';

import 'test_data.dart';

/// Longer than the search debounce in MealsScreen.
const searchWait = Duration(milliseconds: 500);

Future<void> openChickenCategory(
  WidgetTester tester,
  List<Uri> requests,
) async {
  await tester.pumpWidget(
    MyApp(service: defaultFakeService(requests: requests)),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.text('Chicken'));
  await tester.pumpAndSettle();
}

void main() {
  testWidgets('tapping a category opens its meals in a grid', (tester) async {
    final requests = <Uri>[];
    await openChickenCategory(tester, requests);

    expect(find.byType(MealsScreen), findsOneWidget);
    expect(find.byType(GridView), findsOneWidget);
    expect(find.byType(MealGridTile), findsNWidgets(3));
    expect(find.text('Chicken Handi'), findsOneWidget);
    expect(
      requests.last.toString(),
      'https://www.themealdb.com/api/json/v1/1/filter.php?c=Chicken',
    );
  });

  testWidgets('search uses search.php and keeps only this category', (
    tester,
  ) async {
    final requests = <Uri>[];
    await openChickenCategory(tester, requests);

    await tester.enterText(find.byType(TextField), 'chicken');
    await tester.pump(searchWait);
    await tester.pumpAndSettle();

    expect(requests.last.path, endsWith('search.php'));
    expect(requests.last.queryParameters['s'], 'chicken');
    // "Chicken Fudge" is a Dessert in the fake data, so it must be hidden.
    expect(find.text('Chicken Handi'), findsOneWidget);
    expect(find.text('Chicken Fudge'), findsNothing);
    expect(find.byType(MealGridTile), findsOneWidget);
  });

  testWidgets('clearing the search shows the whole category again', (
    tester,
  ) async {
    final requests = <Uri>[];
    await openChickenCategory(tester, requests);

    await tester.enterText(find.byType(TextField), 'chicken');
    await tester.pump(searchWait);
    await tester.pumpAndSettle();
    final requestsBeforeClear = requests.length;

    await tester.tap(find.byTooltip('Исчисти'));
    await tester.pump(searchWait);
    await tester.pumpAndSettle();

    expect(find.byType(MealGridTile), findsNWidgets(3));
    // The category list is cached, so clearing doesn't hit the API again.
    expect(requests.length, requestsBeforeClear);
  });

  testWidgets('shows a message when the search finds nothing', (tester) async {
    final service = fakeService((endpoint, query) {
      if (endpoint == 'categories.php') return categoriesResponse;
      if (endpoint == 'filter.php') return chickenMealsResponse;
      return {'meals': null};
    });
    await tester.pumpWidget(MyApp(service: service));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();

    await tester.enterText(find.byType(TextField), 'xyz');
    await tester.pump(searchWait);
    await tester.pumpAndSettle();

    expect(find.byType(MealGridTile), findsNothing);
    expect(
      find.text('Нема јадења за „xyz“ во категоријата Chicken.'),
      findsOneWidget,
    );
  });
}
