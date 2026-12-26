import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/l10n/app_strings.dart';
import 'package:minar_mobile/services/qibla_compass_service.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/screens/home_screen.dart';
import 'package:minar_mobile/ui/widgets/qibla_sheet.dart';
import 'package:minar_mobile/utils/qibla.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('Qibla great-circle bearing calculations', () {
    test('matches known bearings across global cities', () {
      expect(Qibla.tryBearingFrom(41.0082, 28.9784), closeTo(151.6, 0.5)); // Istanbul
      expect(Qibla.tryBearingFrom(51.5074, -0.1278), closeTo(118.9, 0.5)); // London
      expect(Qibla.tryBearingFrom(40.7128, -74.0060), closeTo(58.5, 0.5)); // New York
      expect(Qibla.tryBearingFrom(35.6762, 139.6503), closeTo(293.0, 0.5)); // Tokyo
      expect(Qibla.tryBearingFrom(-33.8688, 151.2093), closeTo(277.5, 0.5)); // Sydney
      expect(Qibla.tryBearingFrom(-6.2088, 106.8456), closeTo(295.2, 0.5)); // Jakarta
      expect(Qibla.tryBearingFrom(55.6761, 12.5683), closeTo(138.2, 0.5)); // Copenhagen
      expect(Qibla.tryBearingFrom(0.0, 0.0), closeTo(58.5, 0.5)); // Equator / Prime meridian
    });

    test('handles exact meridian, pole, Kaaba, antipode, and invalid edge cases', () {
      expect(Qibla.tryBearingFrom(0.0, Qibla.kaabaLongitude), closeTo(0.0, 1e-6));
      expect(Qibla.tryBearingFrom(50.0, Qibla.kaabaLongitude), closeTo(180.0, 1e-6));
      expect(Qibla.tryBearingFrom(90.0, 0.0), 180.0);
      expect(Qibla.tryBearingFrom(-90.0, 0.0), 0.0);

      expect(Qibla.isAtKaaba(Qibla.kaabaLatitude, Qibla.kaabaLongitude), isTrue);
      expect(Qibla.isAtKaaba(21.4230, 39.8265), isTrue);
      expect(Qibla.isAtKaaba(21.5, 39.8), isFalse);

      // Antipode of Kaaba still yields a finite normalized bearing.
      final antipode = Qibla.tryBearingFrom(-21.4225, -140.1738);
      expect(antipode, isNotNull);
      expect(antipode!, inInclusiveRange(0.0, 360.0));

      expect(Qibla.tryBearingFrom(double.nan, 0.0), isNull);
      expect(Qibla.tryBearingFrom(0.0, double.infinity), isNull);
      expect(Qibla.tryBearingFrom(91.0, 0.0), isNull);
      expect(Qibla.tryBearingFrom(-91.0, 0.0), isNull);
      expect(Qibla.tryBearingFrom(0.0, 181.0), isNull);
      expect(Qibla.tryBearingFrom(0.0, -181.0), isNull);

      expect(
        Qibla.distanceToKaabaKm(Qibla.kaabaLatitude, Qibla.kaabaLongitude),
        closeTo(0.0, 1e-6),
      );
      expect(Qibla.distanceToKaabaKm(41.0082, 28.9784), closeTo(2390.0, 30.0));
      expect(
        () => Qibla.distanceToKaabaKm(double.nan, 0.0),
        throwsArgumentError,
      );
      expect(
        () => Qibla.distanceToKaabaKm(0.0, double.infinity),
        throwsArgumentError,
      );
      expect(() => Qibla.distanceToKaabaKm(91.0, 0.0), throwsArgumentError);
    });

    test('normalizes degrees, rounds wrap-around, and computes shortest deltas', () {
      expect(Qibla.normalizeDegrees(-10.0), closeTo(350.0, 1e-9));
      expect(Qibla.normalizeDegrees(360.0), 0.0);
      expect(Qibla.normalizeDegrees(725.0), closeTo(5.0, 1e-9));
      expect(Qibla.roundedDegrees(359.6), 0);
      expect(Qibla.roundedDegrees(151.6), 152);

      expect(Qibla.shortestAngleDelta(350.0, 10.0), closeTo(20.0, 1e-9));
      expect(Qibla.shortestAngleDelta(10.0, 350.0), closeTo(-20.0, 1e-9));
      expect(Qibla.shortestAngleDelta(358.0, 2.0), closeTo(4.0, 1e-9));
      expect(Qibla.shortestAngleDelta(2.0, 358.0), closeTo(-4.0, 1e-9));
      expect(Qibla.shortestAngleDelta(150.0, 150.0), 0.0);
    });

    test('checks alignment tolerance and maps all 8 cardinal sectors', () {
      expect(Qibla.isAligned(150.0, 154.0), isTrue);
      expect(Qibla.isAligned(154.0, 150.0), isTrue);
      expect(Qibla.isAligned(150.0, 154.1), isFalse);
      expect(Qibla.isAligned(358.0, 2.0), isTrue);

      expect(Qibla.cardinalKey(0.0), 'N');
      expect(Qibla.cardinalKey(359.9), 'N');
      expect(Qibla.cardinalKey(22.4), 'N');
      expect(Qibla.cardinalKey(22.5), 'NE');
      expect(Qibla.cardinalKey(90.0), 'E');
      expect(Qibla.cardinalKey(135.0), 'SE');
      expect(Qibla.cardinalKey(180.0), 'S');
      expect(Qibla.cardinalKey(225.0), 'SW');
      expect(Qibla.cardinalKey(270.0), 'W');
      expect(Qibla.cardinalKey(315.0), 'NW');
    });
  });

  group('StorageService coordinate persistence', () {
    test('stores and clears local latitude and longitude', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      expect(storage.latitude, isNull);
      expect(storage.longitude, isNull);

      storage.setCoordinates(latitude: 41.008, longitude: 28.978);
      expect(storage.latitude, 41.008);
      expect(storage.longitude, 28.978);

      storage.setCoordinates();
      expect(storage.latitude, isNull);
      expect(storage.longitude, isNull);
    });
  });

  group('AppStrings Qibla localization', () {
    test('provides non-empty strings across all 5 languages', () {
      for (final code in ['en', 'tr', 'da', 'de', 'ar']) {
        final s = AppStrings.get(code);
        expect(s.qiblaTitle, isNotEmpty);
        expect(s.qiblaTooltip, isNotEmpty);
        expect(s.qiblaFromNorth, isNotEmpty);
        expect(s.qiblaAligned, isNotEmpty);
        expect(s.qiblaTurnLeft, isNotEmpty);
        expect(s.qiblaTurnRight, isNotEmpty);
        expect(s.qiblaCalibrateHint, isNotEmpty);
        expect(s.qiblaInterferenceHint, isNotEmpty);
        expect(s.qiblaSensorUnavailable, isNotEmpty);
        expect(s.qiblaNoLocation, isNotEmpty);
        expect(s.qiblaAtKaaba, isNotEmpty);
        expect(s.qiblaFlatHint, isNotEmpty);
        expect(s.qiblaOfflineNote, isNotEmpty);
        for (final key in Qibla.cardinalKeys) {
          expect(s.cardinalLabel(key), isNotEmpty);
        }
      }
    });
  });

  group('QiblaSheet widget behavior', () {
    testWidgets('shows no-location state and does not start sensor stream',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      var listened = 0;
      final service = QiblaCompassService(
        streamFactory: ({latitude, longitude}) {
          listened++;
          return const Stream.empty();
        },
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QiblaSheet(controller: controller, compassService: service),
        ),
      ));
      await tester.pump();

      expect(find.text(AppStrings.en.qiblaNoLocation), findsOneWidget);
      expect(listened, 0);
    });

    testWidgets('handles At-Kaaba state without starting sensor stream',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
        'minar_city': 'Makkah',
        'minar_country': 'Saudi Arabia',
        'minar_latitude': Qibla.kaabaLatitude,
        'minar_longitude': Qibla.kaabaLongitude,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      var listened = 0;
      final service = QiblaCompassService(
        streamFactory: ({latitude, longitude}) {
          listened++;
          return const Stream.empty();
        },
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QiblaSheet(controller: controller, compassService: service),
        ),
      ));
      await tester.pump();

      expect(find.text(AppStrings.en.qiblaAtKaaba), findsOneWidget);
      expect(listened, 0);
    });

    testWidgets('falls back to static bearing when compass is unavailable',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
        'minar_city': 'Istanbul',
        'minar_country': 'Türkiye',
        'minar_latitude': 41.0082,
        'minar_longitude': 28.9784,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      final service = QiblaCompassService(
        streamFactory: ({latitude, longitude}) => Stream.value(
          const CompassReading(isAvailable: false, accuracy: -1),
        ),
      );

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QiblaSheet(controller: controller, compassService: service),
        ),
      ));
      await tester.pumpAndSettle();

      expect(find.text('152° SE'), findsOneWidget);
      expect(find.text(AppStrings.en.qiblaSensorUnavailable), findsOneWidget);
    });

    testWidgets(
        'shows calibration, turn hint, alignment, and cancels sensor on background/dispose',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
        'minar_city': 'Istanbul',
        'minar_country': 'Türkiye',
        'minar_latitude': 41.0082,
        'minar_longitude': 28.9784,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      var listenCount = 0;
      var cancelCount = 0;
      final controllers = <StreamController<CompassReading>>[];
      late StreamController<CompassReading> activeCtrl;
      final service = QiblaCompassService(
        streamFactory: ({latitude, longitude}) {
          listenCount++;
          final ctrl = StreamController<CompassReading>.broadcast(
            onCancel: () => cancelCount++,
          );
          controllers.add(ctrl);
          activeCtrl = ctrl;
          return ctrl.stream;
        },
      );
      addTearDown(() async {
        for (final ctrl in controllers) {
          if (!ctrl.isClosed) await ctrl.close();
        }
      });

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: QiblaSheet(controller: controller, compassService: service),
        ),
      ));
      await tester.pump();
      expect(listenCount, 1);

      // Low accuracy shows calibration hint + turn-right guidance (130 -> 152 = +22).
      activeCtrl.add(
        const CompassReading(isAvailable: true, accuracy: 1, heading: 130.0),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.en.qiblaCalibrateHint), findsOneWidget);
      expect(find.textContaining(AppStrings.en.qiblaTurnRight), findsOneWidget);

      // High accuracy + aligned heading clears calibration hint and highlights alignment.
      activeCtrl.add(
        const CompassReading(isAvailable: true, accuracy: 3, heading: 152.0),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.en.qiblaCalibrateHint), findsNothing);
      expect(find.text(AppStrings.en.qiblaAligned), findsOneWidget);

      // Magnetic interference suppresses alignment highlight and shows interference hint.
      activeCtrl.add(
        const CompassReading(
          isAvailable: true,
          accuracy: 3,
          heading: 152.0,
          magneticInterference: true,
          fieldUt: 95.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.en.qiblaAligned), findsNothing);
      expect(find.text(AppStrings.en.qiblaInterferenceHint), findsOneWidget);

      // Steep tilt suppresses alignment highlight and holds hysteresis until < 35°.
      activeCtrl.add(
        const CompassReading(
          isAvailable: true,
          accuracy: 3,
          heading: 152.0,
          tiltDeg: 48.0,
          magneticInterference: false,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.en.qiblaAligned), findsNothing);
      expect(find.text(AppStrings.en.qiblaFlatHint), findsOneWidget);

      // Hysteresis: 37° stays in tilted state.
      activeCtrl.add(
        const CompassReading(
          isAvailable: true,
          accuracy: 3,
          heading: 152.0,
          tiltDeg: 37.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.en.qiblaAligned), findsNothing);
      expect(find.text(AppStrings.en.qiblaFlatHint), findsOneWidget);

      // 34° clears tilted state and restores alignment highlight.
      activeCtrl.add(
        const CompassReading(
          isAvailable: true,
          accuracy: 3,
          heading: 152.0,
          tiltDeg: 34.0,
        ),
      );
      await tester.pumpAndSettle();
      expect(find.text(AppStrings.en.qiblaAligned), findsOneWidget);

      // Unreliable accuracy (0) suppresses alignment highlight and shows calibration hint.
      activeCtrl.add(
        const CompassReading(
          isAvailable: true,
          accuracy: 0,
          heading: 152.0,
          tiltDeg: 10.0,
        ),
      );
      await tester.pump(const Duration(milliseconds: 400));
      expect(find.text(AppStrings.en.qiblaAligned), findsNothing);
      expect(find.text(AppStrings.en.qiblaCalibrateHint), findsOneWidget);

      // Backgrounding cancels the stream listener immediately.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
      await tester.pump();
      expect(cancelCount, 1);

      // Resume restarts; disposing cancels again.
      tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
      await tester.pump();
      expect(listenCount, 2);
      await tester.pumpWidget(const SizedBox.shrink());
      await tester.pump();
      expect(cancelCount, 2);
    });

    testWidgets('HomeScreen exposes subtle Qibla button in top bar',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_notifications': false,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: HomeScreen(controller: controller),
      ));
      await tester.pump();

      expect(find.byTooltip(AppStrings.en.qiblaTooltip), findsOneWidget);
    });
  });
}
