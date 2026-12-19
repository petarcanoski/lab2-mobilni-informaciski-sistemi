import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart' show Scrollable;

import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/widgets/push_status_card.dart';

import 'test_data.dart';

/// The settings screen's list (the token's SelectableText scrolls too).
final settingsList = find.byType(Scrollable).first;

Future<void> openSettings(WidgetTester tester, FakePushService push) async {
  // A portrait phone screen, like a real device.
  tester.view.physicalSize = const Size(1080, 2340);
  tester.view.devicePixelRatio = 2.75;
  addTearDown(tester.view.reset);

  await tester.pumpWidget(
    await testApp(service: defaultFakeService(), push: push),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Известувања'));
  await tester.pumpAndSettle();
  await tester.scrollUntilVisible(
    find.byType(PushStatusCard),
    200,
    scrollable: settingsList,
  );
}

void main() {
  testWidgets('settings show the FCM status as it becomes ready', (
    tester,
  ) async {
    final push = FakePushService();
    await openSettings(tester, push);

    expect(find.text('Firebase Cloud Messaging'), findsOneWidget);
    expect(find.text('Се чека FCM токен...'), findsOneWidget);

    push.simulateReady('fake-token-123');
    await tester.pumpAndSettle();

    expect(find.text('Претплатен на темата „daily_recipe“'), findsOneWidget);
    expect(find.text('FCM токенот е добиен'), findsOneWidget);
    expect(find.text('fake-token-123'), findsOneWidget);
  });

  testWidgets('the token can be copied', (tester) async {
    String? copied;
    tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
      SystemChannels.platform,
      (call) async {
        if (call.method == 'Clipboard.setData') {
          copied = (call.arguments as Map)['text'] as String;
        }
        return null;
      },
    );
    addTearDown(
      () => tester.binding.defaultBinaryMessenger.setMockMethodCallHandler(
        SystemChannels.platform,
        null,
      ),
    );

    await openSettings(
      tester,
      FakePushService(token: 'fake-token-123', isSubscribedToTopic: true),
    );
    await tester.ensureVisible(find.text('Копирај токен'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('Копирај токен'));
    await tester.pumpAndSettle();

    expect(copied, 'fake-token-123');
    expect(find.text('FCM токенот е копиран.'), findsOneWidget);
  });

  testWidgets('says so when push is not available', (tester) async {
    await openSettings(tester, FakePushService(isAvailable: false));

    expect(
      find.textContaining('Push известувањата не се достапни'),
      findsOneWidget,
    );
    expect(find.text('Копирај токен'), findsNothing);
  });

  testWidgets('tapping a push notification opens a random recipe', (
    tester,
  ) async {
    final push = FakePushService();
    await tester.pumpWidget(
      await testApp(service: defaultFakeService(), push: push),
    );
    await tester.pumpAndSettle();

    push.simulateTap();
    await tester.pumpAndSettle();

    expect(find.byType(MealDetailScreen), findsOneWidget);
    expect(find.text('Рецепт на денот'), findsOneWidget);
    expect(find.text('Random Pie'), findsNWidgets(2));
  });
}
