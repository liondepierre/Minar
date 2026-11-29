import 'package:flutter_test/flutter_test.dart';
import 'package:minar_mobile/services/update_service.dart';

void main() {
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
