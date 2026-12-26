import 'dart:io';

import 'package:flutter/services.dart';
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

    test('stores complete APK under its release version and build', () async {
      final service = UpdateService(
          client: MockClient(
              (_) async => http.Response.bytes([0x50, 0x4b, 3, 4, 5, 6], 200)));
      final file = await service.downloadApk(cache, release);
      expect(file.path, endsWith('updates/minar-update-1.3.1-16.apk'));
      expect((await service.cachedApk(cache, release))?.path, file.path);
      const sameVersionOtherBuild = MinarRelease(
          version: '1.3.1', build: 17, releaseUrl: '', notes: '', apkSize: 6);
      expect(await service.cachedApk(cache, sameVersionOtherBuild), isNull);
      const other = MinarRelease(
          version: '1.3.2', build: 17, releaseUrl: '', notes: '', apkSize: 6);
      expect(await service.cachedApk(cache, other), isNull);
      service.close();
    });

    test('replaces an existing cached APK when retrying', () async {
      final existing = File('${cache.path}/updates/minar-update-1.3.1-16.apk');
      await existing.parent.create(recursive: true);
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
        expect(
            await File('${cache.path}/updates/minar-update-1.3.1-16.apk.part')
                .exists(),
            isFalse);
        service.close();
      }
    });

    test('rejects non-HTTPS APK download URLs', () async {
      const insecureRelease = MinarRelease(
        version: '1.3.1',
        build: 16,
        releaseUrl: 'https://example.com/release',
        notes: '',
        apkUrl: 'http://example.com/update.apk',
        apkSize: 6,
      );
      final service = UpdateService(
        client: MockClient(
          (_) async => http.Response.bytes([0x50, 0x4b, 3, 4, 5, 6], 200),
        ),
      );
      await expectLater(
        service.downloadApk(cache, insecureRelease),
        throwsA(isA<UpdateCheckException>()),
      );
      service.close();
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

    test('uses build number when normalized version tuples match', () {
      final result = UpdateResult(
        installedVersion: '1.2',
        installedBuild: 14,
        release: const MinarRelease(
          version: '1.2.0',
          build: 15,
          releaseUrl: 'https://example.com/release',
          notes: '',
        ),
      );

      expect(result.isUpdateAvailable, isTrue);
    });

    test('checkForUpdate normalizes installedVersion and drops non-HTTPS urls',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const system = MethodChannel('com.minar.app/system');
      messenger.setMockMethodCallHandler(system, (call) async {
        if (call.method == 'getAppMetadata') {
          return {'version': 'v1.4.0+10', 'build': 10};
        }
        return null;
      });
      addTearDown(() => messenger.setMockMethodCallHandler(system, null));

      final service = UpdateService(
        isAndroid: true,
        client: MockClient((_) async => http.Response(
              '{"tag_name":"v1.4.1","html_url":"http://insecure.example/r",'
              '"assets":[{"name":"app.apk","browser_download_url":"http://insecure.example/a.apk","size":10}]}',
              200,
            )),
      );
      addTearDown(service.close);

      final result = await service.checkForUpdate();
      expect(result.installedVersion, '1.4.0');
      expect(result.isUpdateAvailable, isTrue);
      expect(result.release.apkUrl, isNull);
      expect(
        result.release.releaseUrl,
        'https://github.com/liondepierre/Minar/releases',
      );
    });

    test('guards Android-only system and updater channels when not on Android',
        () async {
      TestWidgetsFlutterBinding.ensureInitialized();
      final messenger =
          TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger;
      const system = MethodChannel('com.minar.app/system');
      const updater = MethodChannel('com.minar.app/updater');
      var channelCalls = 0;
      messenger.setMockMethodCallHandler(system, (_) async {
        channelCalls++;
        return true;
      });
      messenger.setMockMethodCallHandler(updater, (_) async {
        channelCalls++;
        return true;
      });
      addTearDown(() {
        messenger.setMockMethodCallHandler(system, null);
        messenger.setMockMethodCallHandler(updater, null);
      });

      final service = UpdateService(isAndroid: false);
      addTearDown(service.close);

      expect(await service.openUrl('https://example.com'), isFalse);
      expect(await service.getCacheDir(), isNull);
      expect(await service.canRequestPackageInstalls(), isFalse);
      expect(await service.openInstallPermissionSettings(), isFalse);
      expect(
        await service.validateApk(filePath: '/tmp/a.apk', version: '1.0.0'),
        isFalse,
      );
      expect(
        await service.installApk(filePath: '/tmp/a.apk', version: '1.0.0'),
        isFalse,
      );
      await expectLater(
        service.getInstalledMetadata(),
        throwsA(isA<UnsupportedError>()),
      );
      expect(channelCalls, 0);
    });
  });
}
