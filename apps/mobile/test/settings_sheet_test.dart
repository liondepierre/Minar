import 'dart:async';
import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minar_mobile/main.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/services/update_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/screens/home_screen.dart';
import 'package:minar_mobile/ui/theme.dart';
import 'package:minar_mobile/ui/widgets/prayer_tile.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

class _CountingPrayerController extends PrayerController {
  int detectCalls = 0;

  _CountingPrayerController(super.storage);

  @override
  Future<bool> autoDetectLocation() async {
    detectCalls++;
    return true;
  }
}

void main() {
  testWidgets('update remains ready after returning from install permission',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
    });
    final controller = PrayerController(await StorageService.init());
    final cache = (await tester
        .runAsync(() => Directory.systemTemp.createTemp('minar-update-ui')))!;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const system = MethodChannel('com.minar.app/system');
    const updater = MethodChannel('com.minar.app/updater');
    var allowed = false;
    var installs = 0;
    var downloads = 0;
    var permissionsOpened = 0;
    messenger.setMockMethodCallHandler(system, (call) async {
      if (call.method == 'getAppMetadata') {
        return {'version': '1.4.3', 'build': 20};
      }
      return null;
    });
    messenger.setMockMethodCallHandler(updater, (call) async {
      switch (call.method) {
        case 'getCacheDir':
          return cache.path;
        case 'validateApk':
          return true;
        case 'canRequestPackageInstalls':
          return allowed;
        case 'openInstallPermissionSettings':
          permissionsOpened++;
          return true;
        case 'installApk':
          installs++;
          return true;
      }
      return null;
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(system, null);
      messenger.setMockMethodCallHandler(updater, null);
      controller.dispose();
      await cache.delete(recursive: true);
    });
    final service = UpdateService(
      isAndroid: true,
      client: MockClient((request) async {
      if (request.url.host == 'api.github.com') {
        return http.Response(
            '{"tag_name":"v1.4.4","assets":[{"name":"update.apk",'
            '"browser_download_url":"https://example.com/update.apk","size":4}]}',
            200);
      }
      downloads++;
      return http.Response.bytes([0x50, 0x4b, 3, 4], 200);
    }));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsSheet(controller: controller, updateService: service),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('About & updates'));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Check for updates'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    expect(find.text('Update Available'), findsOneWidget);
    await tester.runAsync(() async {
      await tester.tap(find.text('Download Update'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();
    expect(permissionsOpened, 1);
    expect(find.text('Update Now'), findsOneWidget);

    // Rebuild the route as can happen after Android's permission screen.
    final reassemble = tester.binding.reassembleApplication();
    await tester.pump();
    await reassemble;
    await tester.pumpAndSettle();
    expect(find.text('Update Now'), findsOneWidget);
    allowed = true;
    await tester.tap(find.text('Update Now'));
    await tester.pumpAndSettle();
    expect(installs, 1);
    expect(downloads, 1);
  });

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
    await tester.ensureVisible(find.text('Next prayer'));
    await tester.tap(find.text('Next prayer'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('All prayer times').last);
    await tester.pumpAndSettle();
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
    await tester.tap(find.text('Pure AMOLED'));
    await tester.pump();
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
    await controller.setAppTheme('pixel');
    expect(MinarTheme.midnightTop, const Color(0xFF1C2028));
  });

  testWidgets('countdown ticker pauses in background and resumes',
      (tester) async {
    SharedPreferences.setMockInitialValues({'minar_auto_location': false});
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);
    await tester.pump();

    controller.didChangeAppLifecycleState(AppLifecycleState.paused);
    await tester.pump(const Duration(seconds: 1));
    var clockTicks = 0;
    var controllerNotifies = 0;
    controller.clock.addListener(() => clockTicks++);
    controller.addListener(() => controllerNotifies++);
    await tester.pump(const Duration(seconds: 3));
    expect(clockTicks, 0);
    expect(controllerNotifies, 0);

    controller.didChangeAppLifecycleState(AppLifecycleState.resumed);
    clockTicks = 0;
    controllerNotifies = 0;
    await tester.pump(const Duration(seconds: 1));
    expect(clockTicks, greaterThan(0));
    expect(controllerNotifies, 0);
  });

  testWidgets('1s clock tick does not rebuild MaterialApp or PrayerTile',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
      'minar_onboarding_completed': true,
    });
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);

    await tester.pumpWidget(MinarApp(controller: controller));
    await tester.pump();
    await tester.pump();

    var materialAppRebuilds = 0;
    var prayerTileRebuilds = 0;
    final prevCallback = debugOnRebuildDirtyWidget;
    debugOnRebuildDirtyWidget = (Element element, bool builtOnce) {
      if (element.widget is MaterialApp) materialAppRebuilds++;
      if (element.widget is PrayerTile) prayerTileRebuilds++;
      prevCallback?.call(element, builtOnce);
    };
    addTearDown(() => debugOnRebuildDirtyWidget = prevCallback);

    await tester.pump(const Duration(seconds: 3));
    expect(materialAppRebuilds, 0);
    expect(prayerTileRebuilds, 0);
  });

  testWidgets('switching auto location mode invokes autoDetectLocation once',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': true,
      'minar_location_mode': 'ip',
      'minar_notifications': false,
    });
    final controller = _CountingPrayerController(await StorageService.init());
    addTearDown(controller.dispose);
    controller.detectCalls = 0;

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(body: SettingsSheet(controller: controller)),
    ));
    await tester.pump();
    await tester.tap(find.text('Location & prayer times'));
    await tester.pump();
    await tester.tap(find.text('Device'));
    await tester.pump();

    expect(controller.locationMode, 'device');
    expect(controller.detectCalls, 1);

    await tester.tap(find.text('Network IP'));
    await tester.pump();

    expect(controller.locationMode, 'ip');
    expect(controller.detectCalls, 2);
  });

  testWidgets('HomeScreen displays all 6 prayers including Yatsi at default zoom',
      (tester) async {
    await tester.binding.setSurfaceSize(const Size(412, 820));
    addTearDown(() => tester.binding.setSurfaceSize(null));

    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
      'minar_zoom_level': 'default',
    });
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);

    await tester.pumpWidget(MaterialApp(home: HomeScreen(controller: controller)));
    await tester.pump();
    await tester.pump();

    final yatsiTile = find.descendant(
      of: find.byType(PrayerTile),
      matching: find.text('Yatsı'),
    );
    expect(yatsiTile, findsOneWidget);
    final yatsiBox = tester.getRect(yatsiTile);
    expect(yatsiBox.height, greaterThan(0));
  });

  testWidgets('Play Store install opens Play Store on Check for updates',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
    });
    final controller = PrayerController(await StorageService.init());
    addTearDown(controller.dispose);

    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const system = MethodChannel('com.minar.app/system');
    final openedUrls = <String>[];
    messenger.setMockMethodCallHandler(system, (call) async {
      if (call.method == 'getAppMetadata') {
        return {'version': '1.4.7', 'build': 25, 'isPlayStore': true};
      }
      if (call.method == 'openUrl') {
        final args = call.arguments as Map<Object?, Object?>;
        openedUrls.add(args['url'] as String);
        return true;
      }
      return null;
    });
    addTearDown(() => messenger.setMockMethodCallHandler(system, null));

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsSheet(
          controller: controller,
          updateService: UpdateService(isAndroid: true),
        ),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('About & updates'));
    await tester.pump();
    await tester.tap(find.text('Check for updates'));
    await tester.pump();

    expect(openedUrls, ['market://details?id=com.minar.app']);
  });

  testWidgets('null canRequestPackageInstalls defaults to false',
      (tester) async {
    SharedPreferences.setMockInitialValues({
      'minar_auto_location': false,
      'minar_notifications': false,
    });
    final controller = PrayerController(await StorageService.init());
    final cache = (await tester
        .runAsync(() => Directory.systemTemp.createTemp('minar-perm-null')))!;
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const system = MethodChannel('com.minar.app/system');
    const updater = MethodChannel('com.minar.app/updater');
    var installs = 0;
    var permissionsOpened = 0;
    messenger.setMockMethodCallHandler(system, (call) async {
      if (call.method == 'getAppMetadata') {
        return {'version': '1.4.3', 'build': 20, 'allowSelfUpdate': true};
      }
      return null;
    });
    messenger.setMockMethodCallHandler(updater, (call) async {
      switch (call.method) {
        case 'getCacheDir':
          return cache.path;
        case 'validateApk':
          return true;
        case 'canRequestPackageInstalls':
          return null;
        case 'openInstallPermissionSettings':
          permissionsOpened++;
          return true;
        case 'installApk':
          installs++;
          return true;
      }
      return null;
    });
    addTearDown(() async {
      messenger.setMockMethodCallHandler(system, null);
      messenger.setMockMethodCallHandler(updater, null);
      controller.dispose();
      await cache.delete(recursive: true);
    });
    final service = UpdateService(
      isAndroid: true,
      client: MockClient((request) async {
        if (request.url.host == 'api.github.com') {
          return http.Response(
              '{"tag_name":"v1.4.4","assets":[{"name":"update.apk",'
              '"browser_download_url":"https://example.com/update.apk","size":4}]}',
              200);
        }
        return http.Response.bytes([0x50, 0x4b, 3, 4], 200);
      }),
    );

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsSheet(controller: controller, updateService: service),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('About & updates'));
    await tester.pump();
    await tester.runAsync(() async {
      await tester.tap(find.text('Check for updates'));
      await Future<void>.delayed(const Duration(milliseconds: 200));
    });
    await tester.pumpAndSettle();
    await tester.runAsync(() async {
      await tester.tap(find.text('Download Update'));
      await Future<void>.delayed(const Duration(milliseconds: 300));
    });
    await tester.pumpAndSettle();

    expect(permissionsOpened, 1);
    expect(installs, 0);
  });

  testWidgets('disposing SettingsSheet during pending update check does not throw',
      (tester) async {
    SharedPreferences.setMockInitialValues({'minar_auto_location': false});
    final controller = PrayerController(await StorageService.init());
    final messenger =
        TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
    const system = MethodChannel('com.minar.app/system');
    messenger.setMockMethodCallHandler(system, (call) async {
      if (call.method == 'getAppMetadata') {
        return {
          'version': '1.4.3',
          'build': 20,
          'isPlayStore': false,
          'allowSelfUpdate': true,
        };
      }
      return null;
    });
    final completer = Completer<http.Response>();
    final service = UpdateService(
      isAndroid: true,
      client: MockClient((_) => completer.future),
    );
    addTearDown(() {
      messenger.setMockMethodCallHandler(system, null);
      service.close();
      controller.dispose();
    });

    await tester.pumpWidget(MaterialApp(
      home: Scaffold(
        body: SettingsSheet(controller: controller, updateService: service),
      ),
    ));
    await tester.pump();
    await tester.tap(find.text('About & updates'));
    await tester.pump();
    await tester.tap(find.text('Check for updates'));
    await tester.pump();

    // Dispose the sheet before the network request finishes.
    await tester.pumpWidget(const MaterialApp(home: Scaffold()));
    completer.complete(http.Response(
      '{"tag_name":"v1.4.4","assets":[]}',
      200,
    ));
    await tester.pump();

    expect(tester.takeException(), isNull);
  });
}
