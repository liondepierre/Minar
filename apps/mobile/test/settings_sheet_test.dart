import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  testWidgets('Settings opens focused pages and returns to the menu',
      (tester) async {
    SharedPreferences.setMockInitialValues({'minar_auto_location': false});
    final controller = PrayerController(await StorageService.init());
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

    await tester.tap(find.byTooltip('Back'));
    await tester.pump();
    expect(find.text('Settings'), findsOneWidget);
    expect(find.text('Prayer Notifications'), findsNothing);

    await tester.tap(find.text('Appearance & language'));
    await tester.pump();
    expect(find.text('App Language'), findsOneWidget);
  });
}
