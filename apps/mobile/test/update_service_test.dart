import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:http/http.dart' as http;
import 'package:http/testing.dart';
import 'package:minar_mobile/services/update_service.dart';

void main() {
  group('APK downloads', () {
    late Directory cache;
    const release = MinarRelease(
      version: '1.3.1',
      build: 16,
      releaseUrl: 'https://example.com/release',
      notes: '',
      apkUrl: 'https://example.com/update.apk',
      apkSize: 6,
    );

    setUp(() async =>
        cache = await Directory.systemTemp.createTemp('minar-update-test'));
    tearDown(() async => cache.delete(recursive: true));

    test('stores complete APK under its release version', () async {
      final service = UpdateService(
          client: MockClient(
              (_) async => http.Response.bytes([0x50, 0x4b, 3, 4, 5, 6], 200)));
      final file = await service.downloadApk(cache, release);
      expect(file.path, endsWith('minar-update-1.3.1.apk'));
      expect((await service.cachedApk(cache, release))?.path, file.path);
      const other = MinarRelease(
          version: '1.3.2', build: 17, releaseUrl: '', notes: '', apkSize: 6);
      expect(await service.cachedApk(cache, other), isNull);
      service.close();
    });

    test('replaces an existing cached APK when retrying', () async {
      final existing = File('${cache.path}/minar-update-1.3.1.apk');
      await existing.writeAsBytes([0, 0, 0, 0]);
      final service = UpdateService(
          client: MockClient(
              (_) async => http.Response.bytes([0x50, 0x4b, 3, 4, 5, 6], 200)));

      final file = await service.downloadApk(cache, release);

      expect(await file.length(), 6);
      expect(await service.cachedApk(cache, release), isNotNull);
      service.close();
    });

    test('rejects HTTP errors, malformed and incomplete files', () async {
      for (final response in [
        http.Response('not found', 404),
        http.Response.bytes([1, 2, 3, 4, 5, 6], 200),
        http.Response.bytes([0x50, 0x4b, 3, 4], 200),
      ]) {
        final service =
            UpdateService(client: MockClient((_) async => response));
        await expectLater(service.downloadApk(cache, release),
            throwsA(isA<UpdateCheckException>()));
        expect(await service.cachedApk(cache, release), isNull);
        expect(await File('${cache.path}/minar-update-1.3.1.apk.part').exists(),
            isFalse);
        service.close();
      }
    });
  });

  group('UpdateResult', () {
    test('reports newer release version', () {
      final result = UpdateResult(
        installedVersion: '1.2.3',
        installedBuild: 14,
        release: const MinarRelease(
          version: '1.3.0',
          build: 15,
          releaseUrl: 'https://example.com/release',
          notes: '',
        ),
      );

      expect(result.isUpdateAvailable, isTrue);
    });

    test('reports equal version and build as up to date', () {
      final result = UpdateResult(
        installedVersion: '1.2.3',
        installedBuild: 14,
        release: const MinarRelease(
          version: '1.2.3',
          build: 14,
          releaseUrl: 'https://example.com/release',
          notes: '',
        ),
      );

      expect(result.isUpdateAvailable, isFalse);
    });

    test('uses build number when versions match', () {
      final result = UpdateResult(
        installedVersion: '1.2.3',
        installedBuild: 14,
        release: const MinarRelease(
          version: '1.2.3',
          build: 15,
          releaseUrl: 'https://example.com/release',
          notes: '',
        ),
      );

      expect(result.isUpdateAvailable, isTrue);
    });
  });
}
