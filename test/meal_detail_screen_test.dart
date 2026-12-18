import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/main.dart';
import 'package:recipes/models/meal.dart';
import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/widgets/ingredient_list.dart';
import 'package:recipes/widgets/status_views.dart';
import 'package:recipes/widgets/youtube_button.dart';

import 'test_data.dart';

void main() {
  testWidgets('tapping a meal opens its recipe loaded via lookup.php', (
    tester,
  ) async {
    final requests = <Uri>[];
    await tester.pumpWidget(
      MyApp(service: defaultFakeService(requests: requests)),
    );
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();

    await tester.tap(find.text('Teriyaki Chicken Casserole'));
    await tester.pumpAndSettle();

    expect(find.byType(MealDetailScreen), findsOneWidget);
    expect(requests.last.path, endsWith('lookup.php'));
    expect(requests.last.queryParameters, {'i': '52772'});
    // Name appears in the app bar and as the page heading.
    expect(find.text('Teriyaki Chicken Casserole'), findsNWidgets(2));
  });

  testWidgets('shows image, ingredients, instructions and YouTube link', (
    tester,
  ) async {
    await tester.pumpWidget(
      MaterialApp(
        home: MealDetailScreen(mealId: '52772', service: defaultFakeService()),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('Chicken'), findsOneWidget); // category chip
    expect(find.text('Japanese'), findsOneWidget); // area chip
    expect(find.text('Состојки (3)'), findsOneWidget);
    expect(find.byType(IngredientList), findsOneWidget);
    expect(find.text('soy sauce'), findsOneWidget);
    expect(find.text('3/4 cup'), findsOneWidget);

    await tester.scrollUntilVisible(find.text('Bake 35 minutes.'), 200);
    expect(find.text('Preheat oven to 350° F.'), findsOneWidget);
    expect(find.byType(YoutubeButton), findsOneWidget);
  });

  testWidgets('hides the YouTube button when there is no video', (
    tester,
  ) async {
    final meal = Meal.fromJson(mealJson(youtube: ''));
    await tester.pumpWidget(
      MaterialApp(home: MealDetailScreen.loaded(meal: meal)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(YoutubeButton), findsNothing);
    expect(find.text('Состојки (3)'), findsOneWidget);
  });

  testWidgets('shows an error with retry when the lookup fails', (
    tester,
  ) async {
    var calls = 0;
    final service = fakeService((endpoint, query) {
      calls++;
      return calls == 1
          ? null
          : {
              'meals': [mealJson()],
            };
    });
    await tester.pumpWidget(
      MaterialApp(
        home: MealDetailScreen(mealId: '52772', service: service),
      ),
    );
    await tester.pumpAndSettle();

    expect(find.byType(ErrorView), findsOneWidget);

    await tester.tap(find.text('Обиди се повторно'));
    await tester.pumpAndSettle();

    expect(find.byType(IngredientList), findsOneWidget);
  });
}
