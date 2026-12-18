import 'package:flutter_test/flutter_test.dart';

import 'package:recipes/main.dart';

void main() {
  testWidgets('shows the app title with the student index', (tester) async {
    await tester.pumpWidget(const MyApp());

    expect(find.text('Рецепти - 233053'), findsOneWidget);
  });
}
