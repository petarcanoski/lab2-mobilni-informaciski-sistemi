import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/main.dart';
import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/widgets/ingredient_list.dart';
import 'package:recipes/widgets/random_meal_button.dart';
import 'package:recipes/widgets/youtube_button.dart';

import 'test_data.dart';

void main() {
  testWidgets('AppBar button opens the full random recipe', (tester) async {
    final requests = <Uri>[];
    await tester.pumpWidget(
      MyApp(service: defaultFakeService(requests: requests)),
    );
    await tester.pumpAndSettle();

    expect(find.byType(RandomMealButton), findsOneWidget);
    await tester.tap(find.byTooltip('Рецепт на денот'));
    await tester.pumpAndSettle();

    expect(requests.last.path, endsWith('random.php'));
    expect(find.byType(MealDetailScreen), findsOneWidget);
    expect(find.text('Рецепт на денот'), findsOneWidget); // badge
    expect(find.text('Random Pie'), findsNWidgets(2));
    expect(find.byType(IngredientList), findsOneWidget);
    // The random meal in the fake data has no video.
    expect(find.byType(YoutubeButton), findsNothing);
    // The recipe came with random.php, so there is no extra lookup.php call.
    expect(requests.where((uri) => uri.path.endsWith('lookup.php')), isEmpty);
  });

  testWidgets('random button is also on the meals screen', (tester) async {
    await tester.pumpWidget(MyApp(service: defaultFakeService()));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Chicken'));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Рецепт на денот'));
    await tester.pumpAndSettle();

    expect(find.text('Random Pie'), findsNWidgets(2));
  });

  testWidgets('shows a SnackBar when the random recipe fails', (tester) async {
    final service = fakeService(
      (endpoint, _) => endpoint == 'categories.php' ? categoriesResponse : null,
    );
    await tester.pumpWidget(MyApp(service: service));
    await tester.pumpAndSettle();

    await tester.tap(find.byTooltip('Рецепт на денот'));
    await tester.pumpAndSettle();

    expect(find.byType(SnackBar), findsOneWidget);
    expect(find.byType(MealDetailScreen), findsNothing);
    // The button is usable again after the failure.
    expect(find.byTooltip('Рецепт на денот'), findsOneWidget);
  });
}
