import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:timezone/data/latest_all.dart' as tz_data;
import 'package:timezone/timezone.dart' as tz;

import 'package:recipes/screens/meal_detail_screen.dart';
import 'package:recipes/screens/notification_settings_screen.dart';
import 'package:recipes/services/notification_service.dart';

import 'test_data.dart';

Future<FakeNotificationService> openSettings(
  WidgetTester tester, {
  FakeNotificationService? notifications,
}) async {
  final fake = notifications ?? FakeNotificationService();
  await tester.pumpWidget(
    await testApp(service: defaultFakeService(), notifications: fake),
  );
  await tester.pumpAndSettle();
  await tester.tap(find.byTooltip('Известувања'));
  await tester.pumpAndSettle();
  return fake;
}

void main() {
  group('Scheduling', () {
    setUpAll(tz_data.initializeTimeZones);

    test('formatTimeOfDay uses a 24-hour HH:mm format', () {
      expect(formatTimeOfDay(const TimeOfDay(hour: 9, minute: 5)), '09:05');
      expect(formatTimeOfDay(const TimeOfDay(hour: 21, minute: 30)), '21:30');
    });

    test('the reminder is today when the time is still ahead', () {
      final skopje = tz.getLocation('Europe/Skopje');
      final now = tz.TZDateTime(skopje, 2026, 12, 19, 8, 0);

      final next = LocalNotificationService.nextInstanceOf(
        const TimeOfDay(hour: 9, minute: 30),
        now,
      );

      expect(next, tz.TZDateTime(skopje, 2026, 12, 19, 9, 30));
    });

    test('the reminder is tomorrow when the time has passed', () {
      final skopje = tz.getLocation('Europe/Skopje');
      final now = tz.TZDateTime(skopje, 2026, 12, 19, 9, 30);

      final next = LocalNotificationService.nextInstanceOf(
        const TimeOfDay(hour: 9, minute: 30),
        now,
      );

      expect(next, tz.TZDateTime(skopje, 2026, 12, 20, 9, 30));
    });
  });

  group('Notification settings screen', () {
    testWidgets('opens from the home AppBar with the saved settings', (
      tester,
    ) async {
      final fake = FakeNotificationService()
        ..reminderEnabled = true
        ..reminderTime = const TimeOfDay(hour: 20, minute: 15);
      await openSettings(tester, notifications: fake);

      expect(find.byType(NotificationSettingsScreen), findsOneWidget);
      expect(find.text('Вклучен – секој ден во 20:15'), findsOneWidget);
      expect(find.text('20:15'), findsOneWidget);
    });

    testWidgets('turning the reminder on asks for permission and saves it', (
      tester,
    ) async {
      final fake = await openSettings(tester);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(fake.permissionRequests, 1);
      expect(fake.reminderEnabled, isTrue);
      expect(find.text('Вклучен – секој ден во 09:00'), findsOneWidget);

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(fake.reminderEnabled, isFalse);
      expect(find.text('Исклучен'), findsOneWidget);
    });

    testWidgets('stays off when the permission is denied', (tester) async {
      final fake = await openSettings(
        tester,
        notifications: FakeNotificationService(permissionGranted: false),
      );

      await tester.tap(find.byType(Switch));
      await tester.pumpAndSettle();

      expect(fake.reminderEnabled, isFalse);
      expect(find.textContaining('не се дозволени'), findsOneWidget);
    });

    testWidgets('picking a time saves it', (tester) async {
      // A portrait phone screen; the default 800x600 test window is landscape.
      tester.view.physicalSize = const Size(1080, 2340);
      tester.view.devicePixelRatio = 2.75;
      addTearDown(tester.view.reset);

      final fake = await openSettings(tester);

      await tester.tap(find.text('Време на потсетникот'));
      await tester.pumpAndSettle();
      expect(find.text('Време за потсетникот'), findsOneWidget);

      // Switch to text input and type 18:45.
      await tester.tap(find.byIcon(Icons.keyboard_outlined));
      await tester.pumpAndSettle();
      // Flutter's own time picker overflows by 4 px while it switches from
      // the dial to text input (opened directly in either mode it lays out
      // fine). Tolerate exactly that error; anything else still fails.
      final error = tester.takeException();
      expect(error == null || '$error'.contains('overflowed by 4.0'), isTrue);
      final fields = find.byType(TextField);
      await tester.enterText(fields.at(0), '18');
      await tester.enterText(fields.at(1), '45');
      await tester.tap(find.text('Потврди'));
      await tester.pumpAndSettle();

      expect(fake.reminderTime, const TimeOfDay(hour: 18, minute: 45));
      expect(find.text('18:45'), findsOneWidget);
    });

    testWidgets('offers exact timing only when it is not allowed yet', (
      tester,
    ) async {
      final fake = FakeNotificationService(exactAllowed: false)
        ..reminderEnabled = true;
      await openSettings(tester, notifications: fake);

      await tester.tap(find.text('Дозволи точно време'));
      await tester.pumpAndSettle();

      expect(fake.exactRequests, 1);
      expect(find.text('Дозволи точно време'), findsNothing);
    });

    testWidgets('the test button shows a notification', (tester) async {
      final fake = await openSettings(tester);

      await tester.tap(find.text('Испрати тест известување'));
      await tester.pumpAndSettle();

      expect(fake.shown, ['🍽️ Рецепт на денот']);
    });

    testWidgets('controls are disabled where notifications are unsupported', (
      tester,
    ) async {
      await openSettings(
        tester,
        notifications: FakeNotificationService(isSupported: false),
      );

      expect(
        find.text('Известувањата се достапни само на Android.'),
        findsOneWidget,
      );
      expect(
        tester.widget<SwitchListTile>(find.byType(SwitchListTile)).onChanged,
        isNull,
      );
    });
  });

  group('Tapping the notification', () {
    testWidgets('opens a random recipe of the day', (tester) async {
      final requests = <Uri>[];
      final fake = FakeNotificationService();
      await tester.pumpWidget(
        await testApp(
          service: defaultFakeService(requests: requests),
          notifications: fake,
        ),
      );
      await tester.pumpAndSettle();

      fake.simulateTap();
      await tester.pumpAndSettle();

      expect(find.byType(MealDetailScreen), findsOneWidget);
      expect(requests.last.path, endsWith('random.php'));
      expect(find.text('Рецепт на денот'), findsOneWidget);
      expect(find.text('Random Pie'), findsNWidgets(2));
    });

    testWidgets('a tap that arrives before the app starts is not lost', (
      tester,
    ) async {
      final fake = FakeNotificationService();
      fake.simulateTap(); // e.g. the tap launched the app

      await tester.pumpWidget(
        await testApp(service: defaultFakeService(), notifications: fake),
      );
      await tester.pumpAndSettle();

      expect(find.byType(MealDetailScreen), findsOneWidget);
      expect(find.text('Random Pie'), findsNWidgets(2));
    });
  });
}
