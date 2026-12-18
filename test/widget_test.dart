import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import 'package:recipes/main.dart';
import 'package:recipes/widgets/category_card.dart';
import 'package:recipes/widgets/status_views.dart';

import 'test_data.dart';

void main() {
  group('Categories screen', () {
    testWidgets('shows the title and a card for every category', (
      tester,
    ) async {
      await tester.pumpWidget(MyApp(service: defaultFakeService()));
      expect(find.byType(LoadingView), findsOneWidget);

      await tester.pumpAndSettle();

      expect(find.text('Рецепти - 233053'), findsOneWidget);
      expect(find.byType(CategoryCard), findsNWidgets(3));
      expect(find.text('Beef'), findsOneWidget);
      expect(
        find.text('Chicken is a type of domesticated fowl.'),
        findsOneWidget,
      );
    });

    testWidgets('search filters categories by name', (tester) async {
      await tester.pumpWidget(MyApp(service: defaultFakeService()));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 'chi');
      await tester.pump();

      expect(find.byType(CategoryCard), findsOneWidget);
      expect(find.text('Chicken'), findsOneWidget);
      expect(find.text('Beef'), findsNothing);

      await tester.enterText(find.byType(TextField), 'pizza');
      await tester.pump();

      expect(find.byType(CategoryCard), findsNothing);
      expect(find.text('Нема категории за „pizza“.'), findsOneWidget);

      await tester.tap(find.byTooltip('Исчисти'));
      await tester.pump();

      expect(find.byType(CategoryCard), findsNWidgets(3));
    });

    testWidgets('shows an error with a working retry button', (tester) async {
      var calls = 0;
      final service = fakeService((endpoint, _) {
        calls++;
        return calls == 1 ? null : categoriesResponse;
      });

      await tester.pumpWidget(MyApp(service: service));
      await tester.pumpAndSettle();

      expect(find.byType(ErrorView), findsOneWidget);

      await tester.tap(find.text('Обиди се повторно'));
      await tester.pumpAndSettle();

      expect(find.byType(CategoryCard), findsNWidgets(3));
    });
  });
}
