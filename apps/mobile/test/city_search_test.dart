import 'dart:async';
import 'dart:convert';

import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minar_mobile/models/calculation_method.dart';
import 'package:minar_mobile/services/diyanet_service.dart';
import 'package:minar_mobile/services/geocoding_service.dart';
import 'package:minar_mobile/services/storage_service.dart';
import 'package:minar_mobile/state/prayer_controller.dart';
import 'package:minar_mobile/ui/screens/first_launch_setup_screen.dart';
import 'package:minar_mobile/ui/widgets/city_search_sheet.dart';
import 'package:minar_mobile/ui/widgets/settings_sheet.dart';
import 'package:shared_preferences/shared_preferences.dart';

void main() {
  group('GeocodingService.searchPlaces & validation', () {
    test('parses metadata and deduplicates keeping highest population',
        () async {
      final client = MockClient((request) async {
        expect(request.url.queryParameters['language'], 'da');
        expect(request.url.queryParameters['format'], 'json');
        return http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'Springfield',
                'country': 'United States',
                'country_code': 'us',
                'admin1': 'Illinois',
                'timezone': 'America/Chicago',
                'latitude': 39.7817,
                'longitude': -89.6501,
                'population': 100000,
              },
              {
                'name': 'Springfield',
                'country': 'United States',
                'country_code': 'US',
                'admin1': 'Illinois',
                'timezone': 'America/Chicago',
                'latitude': 39.7817,
                'longitude': -89.6501,
                'population': 116250,
              },
              {
                'name': 'Springfield',
                'country': 'United States',
                'country_code': 'US',
                'admin1': 'Missouri',
                'timezone': 'America/Chicago',
                'latitude': 37.2090,
                'longitude': -93.2923,
                'population': 169176,
              },
            ],
          }),
          200,
        );
      });

      final result = await GeocodingService.searchPlaces(
        'Springfield',
        language: 'da',
        client: client,
      );

      expect(result.isNetworkError, isFalse);
      expect(result.places.length, 2);
      final illinois = result.places
          .firstWhere((p) => p.admin1 == 'Illinois');
      expect(illinois.population, 116250);
      expect(illinois.countryCode, 'US');
      expect(illinois.flagEmoji, '🇺🇸');
      expect(illinois.subtitle, 'Illinois, United States');
      expect(illinois.timezone, 'America/Chicago');
      expect(illinois.coordinatesLabel, '39.78°N, 89.65°W');
    });

    test('handles HTTP errors and thrown exceptions without throwing',
        () async {
      final serverErr = MockClient((_) async => http.Response('err', 503));
      final r1 = await GeocodingService.searchPlaces('Paris', client: serverErr);
      expect(r1.isNetworkError, isTrue);
      expect(r1.places, isEmpty);

      final throwing = MockClient((_) async => throw Exception('offline'));
      final r2 = await GeocodingService.searchPlaces('Paris', client: throwing);
      expect(r2.isNetworkError, isTrue);
      expect(r2.places, isEmpty);
    });

    test('validates St. Louis and rejects gibberish/double-punctuation', () {
      expect(GeocodingService.isValidPlaceName('St. Louis'), isTrue);
      expect(GeocodingService.isValidPlaceName('St. Petersburg'), isTrue);
      expect(GeocodingService.isValidPlaceName('Düsseldorf'), isTrue);
      expect(GeocodingService.isValidPlaceName('..'), isFalse);
      expect(GeocodingService.isValidPlaceName('--'), isFalse);
      expect(GeocodingService.isValidPlaceName('St.. Louis'), isFalse);
      expect(GeocodingService.isValidPlaceName('Tokyo ..dew.de.'), isFalse);
      expect(GeocodingService.isValidPlaceName('12345'), isFalse);
    });
  });

  group('StorageService recent cities & region', () {
    test('deduplicates, orders most-recent first, and caps at 5', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();

      for (var i = 0; i < 6; i++) {
        storage.addRecentCity(GeocodedPlace(
          city: 'City$i',
          country: 'Country$i',
          countryCode: 'DK',
          admin1: 'Region$i',
          latitude: 55.0 + i,
          longitude: 10.0 + i,
        ));
      }

      expect(storage.recentCities.length, 5);
      expect(storage.recentCities.first.city, 'City5');
      expect(storage.recentCities.last.city, 'City1');

      // Re-adding City2 moves it to front without duplicating
      storage.addRecentCity(const GeocodedPlace(
        city: 'City2',
        country: 'Country2',
        countryCode: 'DK',
        admin1: 'Region2',
        latitude: 57.0,
        longitude: 12.0,
      ));
      expect(storage.recentCities.length, 5);
      expect(storage.recentCities.first.city, 'City2');

      // Region persistence
      storage.region = 'Central Denmark';
      expect(storage.region, 'Central Denmark');
      storage.region = null;
      expect(storage.region, isNull);
    });

    test('rounds saved recent city coordinates to 3 decimal places', () async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      storage.addRecentCity(const GeocodedPlace(
        city: 'Aarhus',
        country: 'Denmark',
        countryCode: 'DK',
        latitude: 56.162939,
        longitude: 10.203921,
      ));
      expect(storage.recentCities.first.latitude, 56.163);
      expect(storage.recentCities.first.longitude, 10.204);
    });
  });

  group('DiyanetService ambiguity protection', () {
    test('rejects match without country metadata in strict country mode',
        () async {
      final service = DiyanetService();
      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'data': [
                {'_id': '123', 'name': 'TRIPOLI', 'name_en': 'Tripoli'},
              ],
            }),
            200,
          ));

      final district = await service.searchDistrict(
        'Tripoli',
        expectedCountry: 'Lebanon',
        client: client,
      );
      expect(district, isNull);
    });

    test('rejects mismatched country and does not collide cache across countries',
        () async {
      final service = DiyanetService();
      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': 'libya-1',
                  'name': 'TRIPOLI',
                  'name_en': 'Tripoli',
                  'country_name': 'Libya',
                },
              ],
            }),
            200,
          ));

      final wrong = await service.searchDistrict(
        'Tripoli',
        expectedCountry: 'Lebanon',
        client: client,
      );
      expect(wrong, isNull);

      final right = await service.searchDistrict(
        'Tripoli',
        expectedCountry: 'Libya',
        client: client,
      );
      expect(right?.id, 'libya-1');

      // Re-checking Lebanon must still return null, not reuse Libya's cached ID
      final stillWrong = await service.searchDistrict(
        'Tripoli',
        expectedCountry: 'Lebanon',
        client: client,
      );
      expect(stillWrong, isNull);
    });

    test('disambiguates multiple same-country districts using region',
        () async {
      final service = DiyanetService();
      final client = MockClient((_) async => http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': 'sp-il',
                  'name': 'SPRINGFIELD',
                  'name_en': 'Springfield',
                  'country_name': 'United States',
                  'state_name': 'Illinois',
                },
                {
                  '_id': 'sp-mo',
                  'name': 'SPRINGFIELD',
                  'name_en': 'Springfield',
                  'country_name': 'United States',
                  'state_name': 'Missouri',
                },
              ],
            }),
            200,
          ));

      final ambiguous = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        client: client,
      );
      expect(ambiguous, isNull);

      final resolved = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        expectedRegion: 'Illinois',
        client: client,
      );
      expect(resolved?.id, 'sp-il');
    });

    test('fetchWeeklyTimings skips lookup when allowDistrictLookup is false',
        () async {
      final service = DiyanetService();
      var called = false;
      final client = MockClient((_) async {
        called = true;
        return http.Response('{}', 200);
      });

      final result = await service.fetchWeeklyTimings(
        city: 'Springfield',
        country: 'United States',
        districtId: null,
        allowDistrictLookup: false,
        client: client,
      );
      expect(result, isNull);
      expect(called, isFalse);
    });

    test('fetchWeeklyTimings keeps valid /monthly when /weekly fails',
        () async {
      final service = DiyanetService();
      final now = DateTime.now();
      final todayStr =
          '${now.year.toString().padLeft(4, '0')}-${now.month.toString().padLeft(2, '0')}-${now.day.toString().padLeft(2, '0')}';

      final client = MockClient((req) async {
        if (req.url.path.endsWith('/weekly')) {
          throw http.ClientException('timeout');
        }
        return http.Response(
          jsonEncode({
            'data': [
              {
                'date': '${todayStr}T00:00:00.000Z',
                'times': {
                  'imsak': '05:00',
                  'gunes': '06:30',
                  'ogle': '12:30',
                  'ikindi': '15:30',
                  'aksam': '18:00',
                  'yatsi': '19:30',
                },
                'hijri_date': {'full_date': '15 Receb 1448'},
              }
            ]
          }),
          200,
        );
      });

      final weekly = await service.fetchWeeklyTimings(
        city: 'Istanbul',
        country: 'Türkiye',
        districtId: '9541',
        client: client,
      );
      expect(weekly, isNotNull);
      expect(weekly!.days.length, 1);
      expect(weekly.days.first.items.first.time, '05:00');
    });

    test('searchDistrict caches separately by expectedRegion', () async {
      final service = DiyanetService();
      var requests = 0;
      final client = MockClient((_) async {
        requests++;
        return http.Response(
          jsonEncode({
            'data': [
              {
                '_id': 'sp-il',
                'name': 'Springfield (Illinois)',
                'country_name_en': 'United States',
                'state_name_en': 'Illinois',
              },
              {
                '_id': 'sp-ma',
                'name': 'Springfield (Massachusetts)',
                'country_name_en': 'United States',
                'state_name_en': 'Massachusetts',
              },
            ]
          }),
          200,
        );
      });

      final il = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        expectedRegion: 'Illinois',
        client: client,
      );
      final ma = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        expectedRegion: 'Massachusetts',
        client: client,
      );

      expect(il?.id, 'sp-il');
      expect(ma?.id, 'sp-ma');
      expect(requests, 2);
    });

    test('resolves real Diyanet country_id schema across countries and Turkish names',
        () async {
      final service = DiyanetService();
      var countriesCalls = 0;
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/locations/countries')) {
          countriesCalls++;
          return http.Response(
            jsonEncode({
              'data': [
                {'_id': '2', 'name': 'TÜRKİYE', 'name_en': 'TÜRKİYE'},
                {'_id': '13', 'name': 'ALMANYA', 'name_en': 'ALMANYA'},
                {'_id': '15', 'name': 'INGILTERE', 'name_en': 'INGILTERE'},
                {'_id': '26', 'name': 'DANIMARKA', 'name_en': 'DANIMARKA'},
                {'_id': '33', 'name': 'ABD', 'name_en': 'ABD'},
                {'_id': '52', 'name': 'KANADA', 'name_en': 'KANADA'},
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        final q = req.url.queryParameters['q'] ?? '';
        if (q == 'london') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': '9103',
                  'name': 'LONDON',
                  'name_en': 'LONDON',
                  'state_id': '640',
                  'country_id': '52',
                },
                {
                  '_id': '8928',
                  'name': 'LONDON ',
                  'name_en': 'LONDON ',
                  'state_id': '617',
                  'country_id': '33',
                },
                {
                  '_id': '14096',
                  'name': 'LONDRA',
                  'name_en': 'LONDON',
                  'state_id': '725',
                  'country_id': '15',
                },
              ],
            }),
            200,
          );
        }
        if (q == 'aarhus') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': '12620',
                  'name': 'AARHUS',
                  'name_en': 'AARHUS',
                  'state_id': '685',
                  'country_id': '26',
                },
              ],
            }),
            200,
          );
        }
        if (q == 'berlin') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': '11002',
                  'name': 'BERLIN',
                  'name_en': 'BERLIN',
                  'state_id': '852',
                  'country_id': '13',
                },
              ],
            }),
            200,
          );
        }
        if (q == 'istanbul') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': '9541',
                  'name': 'İSTANBUL',
                  'name_en': 'ISTANBUL',
                  'state_id': '539',
                  'country_id': '2',
                },
              ],
            }),
            200,
            headers: {'content-type': 'application/json; charset=utf-8'},
          );
        }
        if (q == 'kopenhag') {
          return http.Response(
            jsonEncode({
              'data': [
                {
                  '_id': '12618',
                  'name': 'KOPENHAG',
                  'name_en': 'KOPENHAGEN',
                  'state_id': '685',
                  'country_id': '26',
                },
              ],
            }),
            200,
          );
        }
        return http.Response(jsonEncode({'data': <dynamic>[]}), 200);
      });

      final ukLondon = await service.searchDistrict(
        'London',
        expectedCountry: 'United Kingdom',
        client: client,
      );
      final caLondon = await service.searchDistrict(
        'London',
        expectedCountry: 'Canada',
        client: client,
      );
      final usLondon = await service.searchDistrict(
        'London',
        expectedCountry: 'United States',
        client: client,
      );
      final aarhus = await service.searchDistrict(
        'Aarhus',
        expectedCountry: 'Denmark',
        client: client,
      );
      final copenhagen = await service.searchDistrict(
        'Copenhagen',
        expectedCountry: 'Denmark',
        client: client,
      );
      final berlin = await service.searchDistrict(
        'Berlin',
        expectedCountry: 'Germany',
        client: client,
      );
      final istanbul = await service.searchDistrict(
        'Istanbul',
        expectedCountry: 'Turkey',
        client: client,
      );

      expect(ukLondon?.id, '14096');
      expect(caLondon?.id, '9103');
      expect(usLondon?.id, '8928');
      expect(aarhus?.id, '12620');
      expect(copenhagen?.id, '12618');
      expect(berlin?.id, '11002');
      expect(istanbul?.id, '9541');
      // Countries endpoint is fetched once and cached for the session.
      expect(countriesCalls, 1);
    });

    test('disambiguates same-country Diyanet districts using /locations/states',
        () async {
      final service = DiyanetService();
      final client = MockClient((req) async {
        if (req.url.path.endsWith('/locations/countries')) {
          return http.Response(
            jsonEncode({
              'data': [
                {'_id': '33', 'name': 'ABD', 'name_en': 'ABD'},
              ],
            }),
            200,
          );
        }
        if (req.url.path.endsWith('/locations/states')) {
          expect(req.url.queryParameters['countryId'], '33');
          return http.Response(
            jsonEncode({
              'data': [
                {'_id': '10', 'name': 'ILLINOIS', 'name_en': 'ILLINOIS'},
                {'_id': '20', 'name': 'MISSOURI', 'name_en': 'MISSOURI'},
              ],
            }),
            200,
          );
        }
        return http.Response(
          jsonEncode({
            'data': [
              {
                '_id': 'sp-il',
                'name': 'SPRINGFIELD',
                'name_en': 'SPRINGFIELD',
                'country_id': '33',
                'state_id': '10',
              },
              {
                '_id': 'sp-mo',
                'name': 'SPRINGFIELD',
                'name_en': 'SPRINGFIELD',
                'country_id': '33',
                'state_id': '20',
              },
            ],
          }),
          200,
        );
      });

      final ambiguous = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        client: client,
      );
      expect(ambiguous, isNull);

      final resolved = await service.searchDistrict(
        'Springfield',
        expectedCountry: 'United States',
        expectedRegion: 'Illinois',
        client: client,
      );
      expect(resolved?.id, 'sp-il');
    });
  });

  group('CitySearchSheet widget tests', () {
    testWidgets('shows recent and popular cities when query is empty',
        (tester) async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();
      storage.addRecentCity(const GeocodedPlace(
        city: 'Ejstrupholm',
        country: 'Denmark',
        countryCode: 'DK',
        admin1: 'Central Denmark',
        timezone: 'Europe/Copenhagen',
        latitude: 55.97,
        longitude: 9.29,
      ));
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: CitySearchSheet(controller: controller)),
      ));
      await tester.pump();

      expect(find.text('RECENT CITIES'), findsOneWidget);
      expect(find.text('POPULAR CITIES'), findsOneWidget);
      expect(find.text('Ejstrupholm'), findsOneWidget);
      expect(find.text('Central Denmark, Denmark'), findsOneWidget);
      expect(find.text('Istanbul'), findsOneWidget);
    });

    testWidgets(
        'debounces input, displays disambiguation details, and returns tapped place',
        (tester) async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      var requests = 0;
      final client = MockClient((request) async {
        requests++;
        return http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'Springfield',
                'country': 'United States',
                'country_code': 'US',
                'admin1': 'Illinois',
                'timezone': 'America/Chicago',
                'latitude': 39.78,
                'longitude': -89.65,
                'population': 116250,
              },
              {
                'name': 'Springfield',
                'country': 'United States',
                'country_code': 'US',
                'admin1': 'Missouri',
                'timezone': 'America/Chicago',
                'latitude': 37.21,
                'longitude': -93.29,
                'population': 169176,
              },
            ],
          }),
          200,
        );
      });

      GeocodedPlace? picked;
      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: Builder(
            builder: (context) => ElevatedButton(
              onPressed: () async {
                picked = await showCitySearchSheet(
                  context: context,
                  controller: controller,
                  client: client,
                );
              },
              child: const Text('Open'),
            ),
          ),
        ),
      ));

      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      await tester.enterText(find.byType(TextField), 's');
      await tester.pump(const Duration(milliseconds: 350));
      expect(find.text('Type at least 2 letters to search'), findsOneWidget);
      expect(requests, 0);

      await tester.enterText(find.byType(TextField), 'Springfield');
      await tester.pump(const Duration(milliseconds: 100));
      expect(requests, 0); // Still debouncing
      await tester.pump(const Duration(milliseconds: 250));
      await tester.pumpAndSettle();

      expect(requests, 1);
      expect(find.text('Illinois, United States'), findsOneWidget);
      expect(find.text('Missouri, United States'), findsOneWidget);
      expect(find.text('US'), findsNWidgets(2));
      expect(find.textContaining('39.78°N, 89.65°W'), findsNothing);
      expect(find.textContaining('🇺🇸'), findsNothing);

      await tester.tap(find.text('Missouri, United States'));
      await tester.pumpAndSettle();

      expect(picked?.city, 'Springfield');
      expect(picked?.admin1, 'Missouri');
    });

    testWidgets('keeps header below status bar when keyboard is open',
        (tester) async {
      await tester.binding.setSurfaceSize(const Size(412, 915));
      addTearDown(() => tester.binding.setSurfaceSize(null));
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        builder: (ctx, child) => MediaQuery(
          data: const MediaQueryData(
            size: Size(412, 915),
            padding: EdgeInsets.only(top: 48),
            viewPadding: EdgeInsets.only(top: 48),
            viewInsets: EdgeInsets.only(bottom: 340),
          ),
          child: child!,
        ),
        home: Scaffold(
          body: Builder(
            builder: (context) => TextButton(
              onPressed: () => showCitySearchSheet(
                context: context,
                controller: controller,
              ),
              child: const Text('Open'),
            ),
          ),
        ),
      ));
      await tester.tap(find.text('Open'));
      await tester.pumpAndSettle();

      final titleTop = tester.getTopLeft(find.text('Search City')).dy;
      final closeTop = tester.getTopLeft(find.byIcon(Icons.close_rounded)).dy;
      expect(titleTop, greaterThanOrEqualTo(64.0));
      expect(closeTop, greaterThanOrEqualTo(64.0));
      expect(tester.takeException(), isNull);
    });

    testWidgets('ignores stale out-of-order responses', (tester) async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      final first = Completer<http.Response>();
      final client = MockClient((request) async {
        final name = request.url.queryParameters['name'];
        if (name == 'Old') return first.future;
        return http.Response(
          jsonEncode({
            'results': [
              {
                'name': 'NewCity',
                'country': 'Denmark',
                'country_code': 'DK',
                'admin1': 'Capital Region',
                'latitude': 55.67,
                'longitude': 12.57,
              },
            ],
          }),
          200,
        );
      });

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CitySearchSheet(controller: controller, client: client),
        ),
      ));

      await tester.enterText(find.byType(TextField), 'Old');
      await tester.pump(const Duration(milliseconds: 350));

      await tester.enterText(find.byType(TextField), 'New');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();
      expect(find.text('NewCity'), findsOneWidget);

      // Now complete stale request
      first.complete(http.Response(
        jsonEncode({
          'results': [
            {
              'name': 'StaleCity',
              'country': 'Japan',
              'country_code': 'JP',
              'latitude': 35.67,
              'longitude': 139.65,
            },
          ],
        }),
        200,
      ));
      await tester.pumpAndSettle();

      expect(find.text('NewCity'), findsOneWidget);
      expect(find.text('StaleCity'), findsNothing);
    });

    testWidgets('shows empty state and retryable network error state',
        (tester) async {
      SharedPreferences.setMockInitialValues({'minar_auto_location': false});
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      var fail = true;
      final client = MockClient((_) async {
        if (fail) return http.Response('err', 500);
        return http.Response(jsonEncode({'results': <Object>[]}), 200);
      });

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(
          body: CitySearchSheet(controller: controller, client: client),
        ),
      ));

      await tester.enterText(find.byType(TextField), 'Zzznowhere');
      await tester.pump(const Duration(milliseconds: 350));
      await tester.pumpAndSettle();

      expect(find.text('Retry'), findsOneWidget);
      expect(find.text('POPULAR CITIES'), findsOneWidget);

      fail = false;
      await tester.tap(find.text('Retry'));
      await tester.pumpAndSettle();

      expect(
        find.textContaining("No cities found for 'Zzznowhere'"),
        findsOneWidget,
      );
    });
  });

  group('SettingsSheet & FirstLaunchSetupScreen manual city integration', () {
    testWidgets('SettingsSheet displays verified city card and opens search',
        (tester) async {
      SharedPreferences.setMockInitialValues({
        'minar_auto_location': false,
        'minar_city': 'Aarhus',
        'minar_country': 'Denmark',
        'minar_region': 'Central Denmark',
        'minar_latitude': 56.163,
        'minar_longitude': 10.204,
      });
      final controller = PrayerController(await StorageService.init());
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: Scaffold(body: SettingsSheet(controller: controller)),
      ));
      await tester.pump();

      await tester.tap(find.text('Location & prayer times'));
      await tester.pumpAndSettle();

      expect(find.text('Aarhus'), findsOneWidget);
      expect(find.text('Central Denmark, Denmark'), findsOneWidget);
      expect(find.textContaining('56.16°N'), findsNothing);
      expect(find.text('Change'), findsOneWidget);

      await tester.tap(find.text('Change'));
      await tester.pumpAndSettle();
      expect(find.byType(CitySearchSheet), findsOneWidget);
    });

    testWidgets(
        'FirstLaunchSetupScreen requires verified city and updates recommended method',
        (tester) async {
      SharedPreferences.setMockInitialValues({});
      final storage = await StorageService.init();
      final controller = PrayerController(storage);
      addTearDown(controller.dispose);

      await tester.pumpWidget(MaterialApp(
        home: FirstLaunchSetupScreen(controller: controller),
      ));
      await tester.pump();

      await tester.tap(find.text('Manual City'));
      await tester.pump();

      // Raw city/country fields are gone; tapping start without picking blocks onboarding.
      expect(find.byType(TextField), findsNothing);
      await tester.ensureVisible(find.text('Start Minar'));
      await tester.tap(find.text('Start Minar'));
      await tester.pump();
      expect(
        find.text('Search and pick a city from the results to continue.'),
        findsOneWidget,
      );
      expect(storage.onboardingCompleted, isFalse);

      // Open search sheet and pick a popular city (Chicago -> US -> ISNA)
      await tester.ensureVisible(find.text('Search City'));
      await tester.tap(find.text('Search City'));
      await tester.pumpAndSettle();
      expect(find.byType(CitySearchSheet), findsOneWidget);

      await tester.scrollUntilVisible(
        find.text('Chicago'),
        300,
        scrollable: find
            .descendant(
              of: find.byType(CitySearchSheet),
              matching: find.byType(Scrollable),
            )
            .last,
      );
      await tester.tap(find.text('Chicago'));
      await tester.pumpAndSettle();

      expect(find.text('Chicago'), findsOneWidget);
      expect(find.text('Illinois, United States'), findsOneWidget);
      expect(find.text(CalculationMethod.isna.title), findsOneWidget);
    });
  });
}
