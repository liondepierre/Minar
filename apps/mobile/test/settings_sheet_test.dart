import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/theme.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Settings opens focused pages and returns to the menu',
      (tester) async {
    SharedPreferences.setMockInitialValues({'minar_auto_location': false});
    final storage = await StorageService.init();
    final controller = PrayerController(storage);
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsSheet(controller: controller)),
    ));
    await tester.pump();

    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Notifications'), findsOneWidget);
    expect(find.text('Prayer Notifications'), findsNothing);

    await tester.tap(find.text('Notifications'));
    await tester.pump();
    expect(find.text('Prayer Notifications'), findsOneWidget);
    expect(find.text('Pinned Shade Notification'), findsOneWidget);
    expect(find.text('Settings'), findsNothing);

    storage.pinnedNotificationEnabled = true;
    controller.notifyListeners();
    await tester.pump();
    expect(find.text('Pinned notification style'), findsOneWidget);
    await tester.tap(find.text('Next prayer'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('All prayer times').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.pinnedNotificationStyle, 'schedule');
    await tester.ensureVisible(find.text('Sky Blue'));
    await tester.tap(find.text('Sky Blue'));
    await tester.pump();
    expect(controller.pinnedAccent, 'blue');

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Prayer Notifications'), findsNothing);

    await tester.tap(find.text('Home screen widgets'));
    await tester.pump();
    expect(find.text('Widget style'), findsOneWidget);
    expect(find.text('Widget accent color'), findsOneWidget);
    expect(find.text('Widget text size'), findsOneWidget);
    expect(find.text('Minar Navy'), findsOneWidget);
    await tester.tap(find.text('Minar Navy'));
    await tester.pump(const Duration(milliseconds: 300));
    await tester.tap(find.text('Pure AMOLED').last);
    await tester.pump(const Duration(milliseconds: 300));
    expect(controller.widgetStyle, 'amoled');
    await tester.tap(find.text('Sky Blue'));
    await tester.pump();
    await controller.setWidgetTextSize('maximum');
    expect(storage.widgetAccent, 'blue');
    expect(storage.widgetTextSize, 'maximum');
    await tester.tap(find.text('Show location and date'));
    await tester.pump();
    expect(controller.widgetShowHeader, isFalse);

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    await tester.tap(find.text('Appearance & language'));
    await tester.pump();
    expect(find.text('App Language'), findsOneWidget);
    await controller.setAppTheme('burgundy');
    expect(MinarTheme.midnightTop, const Color(0xFF25131F));
    await controller.setAppTheme('slate');
    expect(MinarTheme.midnightTop, const Color(0xFF202936));
    await controller.setAppTheme('teal');
    expect(MinarTheme.midnightTop, const Color(0xFF092426));
  });

  testWidgets('countdown ticker pauses in background and resumes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'minar_auto_location': false});
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);
    await tester.pump();

    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 1));
    var updates = 0;
    controller.addListener(() => updates++);
    await tester.pump(const Duration(seconds: 3));
    expect(updates, 0);

    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    updates = 0;
    await tester.pump(const Duration(seconds: 1));
    expect(updates, greaterThan(0));
  });
}
