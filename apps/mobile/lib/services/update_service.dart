import 'dart:convert';
import 'dart:io';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class MinarRelease {
  const MinarRelease({
    required this.version,
    required this.build,
    required this.releaseUrl,
    required this.notes,
    this.apkUrl,
    this.apkSize,
  });

  final String version;
  final int build;
  final String releaseUrl;
  final String notes;
  final String? apkUrl;
  final int? apkSize;
}

class UpdateResult {
  const UpdateResult({
    required this.installedVersion,
    required this.installedBuild,
    required this.release,
  });

  final String installedVersion;
  final int installedBuild;
  final MinarRelease release;

  bool get isUpdateAvailable {
    final cmp = _compareVersions(release.version, installedVersion);
    return cmp > 0 || (cmp == 0 && release.build > installedBuild);
  }
}

class UpdateService {
  UpdateService({http.Client? client, bool? isAndroid})
      : _client = client ?? http.Client(),
        _isAndroid = isAndroid ?? Platform.isAndroid;

  static const _systemChannel = MethodChannel('com.minar.app/system');
  static const _updaterChannel = MethodChannel('com.minar.app/updater');
  final http.Client _client;
  final bool _isAndroid;

  bool get isSupportedPlatform => _isAndroid;

  Future<bool> openUrl(String url) async {
    if (!_isAndroid) return false;
    try {
      final launched =
          await _systemChannel.invokeMethod<bool>('openUrl', {'url': url});
      return launched == true;
    } catch (_) {
      return false;
    }
  }

  Future<String?> getCacheDir() async {
    if (!_isAndroid) return null;
    try {
      return await _updaterChannel.invokeMethod<String>('getCacheDir');
    } catch (_) {
      return null;
    }
  }

  Future<bool> canRequestPackageInstalls() async {
    if (!_isAndroid) return false;
    return await _updaterChannel
            .invokeMethod<bool>('canRequestPackageInstalls') ??
        false;
  }

  Future<bool> openInstallPermissionSettings() async {
    if (!_isAndroid) return false;
    final opened = await _updaterChannel
        .invokeMethod<bool>('openInstallPermissionSettings');
    return opened == true;
  }

  Future<bool> validateApk({
    required String filePath,
    required String version,
  }) async {
    if (!_isAndroid) return false;
    return await _updaterChannel.invokeMethod<bool>('validateApk', {
          'filePath': filePath,
          'version': version,
        }) ??
        false;
  }

  Future<bool> installApk({
    required String filePath,
    required String version,
  }) async {
    if (!_isAndroid) return false;
    return await _updaterChannel.invokeMethod<bool>('installApk', {
          'filePath': filePath,
          'version': version,
        }) ??
        false;
  }

  Future<Map<String, dynamic>> getInstalledMetadata() async {
    if (!_isAndroid) {
      throw UnsupportedError('App metadata is only available on Android');
    }
    final metadata = await _systemChannel.invokeMapMethod<String, dynamic>(
      'getAppMetadata',
    );
    if (metadata == null) {
      throw const FormatException('App metadata is unavailable');
    }

    return metadata;
  }

  Future<UpdateResult> checkForUpdate() async {
    final metadata = await getInstalledMetadata();
    final rawInstalled = (metadata['version'] as String?)?.trim() ?? '';
    final installedVersion = _normalizeVersion(rawInstalled);
    final installedBuild = (metadata['build'] as int?) ?? 0;

    if (installedVersion == null || installedVersion.isEmpty) {
      throw const FormatException('Installed app version is unavailable');
    }

    final response = await _client.get(
      Uri.parse(
        'https://api.github.com/repos/liondepierre/Minar/releases/latest',
      ),
      headers: const {
        'Accept': 'application/vnd.github.v3+json',
        'X-GitHub-Api-Version': '2022-11-28',
      },
    ).timeout(const Duration(seconds: 8));

    if (response.statusCode != 200) {
      throw UpdateCheckException(
        'GitHub API returned status ${response.statusCode}',
      );
    }

    final json = jsonDecode(response.body);
    if (json is! Map<String, dynamic>) {
      throw const FormatException('Invalid GitHub release response');
    }

    final rawTag = (json['tag_name'] as String?)?.trim() ?? '';
    final latestVersion = _normalizeVersion(rawTag);
    if (latestVersion == null) {
      throw const FormatException('GitHub release has no valid version tag');
    }

    final rawReleaseUrl = (json['html_url'] as String?)?.trim();
    final releaseUrl = _isValidHttpsUrl(rawReleaseUrl)
        ? rawReleaseUrl!
        : 'https://github.com/liondepierre/Minar/releases';
    final notes = (json['body'] as String?)?.trim() ?? '';

    String? apkUrl;
    int? apkSize;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = (asset['name'] as String?)?.toLowerCase() ?? '';
        final downloadUrl = (asset['browser_download_url'] as String?)?.trim();
        if (name.endsWith('.apk') && _isValidHttpsUrl(downloadUrl)) {
          apkUrl = downloadUrl;
          apkSize = asset['size'] as int?;
          break;
        }
      }
    }

    final releaseBuild = _buildFromTag(rawTag);
    return UpdateResult(
      installedVersion: installedVersion,
      installedBuild: installedBuild,
      release: MinarRelease(
        version: latestVersion,
        build: releaseBuild,
        releaseUrl: releaseUrl,
        notes: notes,
        apkUrl: apkUrl,
        apkSize: apkSize,
      ),
    );
  }

  File _apkFile(Directory cache, MinarRelease release) => File(
      '${cache.path}/updates/minar-update-${release.version}-${release.build}.apk');

  Future<File?> cachedApk(Directory cache, MinarRelease release) async {
    final file = _apkFile(cache, release);
    if (!await file.exists()) return null;
    final size = await file.length();
    if (size < 4 || (release.apkSize != null && size != release.apkSize)) {
      return null;
    }
    final input = await file.open();
    try {
      final header = await input.read(4);
      return header.length == 4 &&
              header[0] == 0x50 &&
              header[1] == 0x4b &&
              header[2] == 0x03 &&
              header[3] == 0x04
          ? file
          : null;
    } finally {
      await input.close();
    }
  }

  Future<File> downloadApk(
    Directory cache,
    MinarRelease release, {
    void Function(double?)? onProgress,
  }) async {
    final url = release.apkUrl;
    if (url == null) throw const UpdateCheckException('No APK in release');
    if (!_isValidHttpsUrl(url)) {
      throw const UpdateCheckException('APK download URL must use HTTPS');
    }
    final file = _apkFile(cache, release);
    final partial = File('${file.path}.part');
    await partial.parent.create(recursive: true);
    try {
      final response = await _client
          .send(http.Request('GET', Uri.parse(url)))
          .timeout(const Duration(seconds: 30));
      if (response.statusCode != 200) {
        throw UpdateCheckException(
            'APK download returned status ${response.statusCode}');
      }
      final total = response.contentLength ?? release.apkSize;
      var received = 0;
      final sink = partial.openWrite();
      try {
        await for (final chunk
            in response.stream.timeout(const Duration(seconds: 30))) {
          sink.add(chunk);
          received += chunk.length;
          onProgress?.call(total != null && total > 0
              ? (received / total).clamp(0.0, 1.0)
              : null);
        }
      } finally {
        await sink.close();
      }
      if ((total != null && received != total) ||
          (release.apkSize != null && received != release.apkSize)) {
        throw const UpdateCheckException('Incomplete APK download');
      }
      if (received < 4) {
        throw const UpdateCheckException('Invalid APK download');
      }
      final input = await partial.open();
      final List<int> header;
      try {
        header = await input.read(4);
      } finally {
        await input.close();
      }
      if (header.length != 4 ||
          header[0] != 0x50 ||
          header[1] != 0x4b ||
          header[2] != 3 ||
          header[3] != 4) {
        throw const UpdateCheckException('Invalid APK download');
      }
      if (await file.exists()) await file.delete();
      return await partial.rename(file.path);
    } finally {
      if (await partial.exists()) await partial.delete();
    }
  }

  void close() => _client.close();
}

class UpdateCheckException implements Exception {
  const UpdateCheckException(this.message);

  final String message;

  @override
  String toString() => message;
}

String? _normalizeVersion(String tag) {
  var normalized =
      tag.trim().replaceFirst(RegExp(r'^v', caseSensitive: false), '');
  normalized = normalized.split('+').first;
  final match = RegExp(r'^([0-9]+(?:\.[0-9]+){0,2})').firstMatch(normalized);
  return match?.group(1);
}

int _buildFromTag(String tag) {
  final buildMatch =
      RegExp(r'[+-]build[._]?([0-9]+)', caseSensitive: false).firstMatch(tag);
  if (buildMatch != null) return int.tryParse(buildMatch.group(1)!) ?? 0;

  final plusMatch = RegExp(r'\+([0-9]+)$').firstMatch(tag);
  return plusMatch == null ? 0 : int.tryParse(plusMatch.group(1)!) ?? 0;
}

bool _isValidHttpsUrl(String? raw) {
  if (raw == null || raw.isEmpty) return false;
  final uri = Uri.tryParse(raw);
  return uri != null && uri.scheme == 'https' && uri.host.isNotEmpty;
}

int _compareVersions(String latest, String current) {
  final normLatest = _normalizeVersion(latest) ?? latest;
  final normCurrent = _normalizeVersion(current) ?? current;
  final latestParts =
      normLatest.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final currentParts =
      normCurrent.split('.').map((p) => int.tryParse(p) ?? 0).toList();
  final len = latestParts.length > currentParts.length
      ? latestParts.length
      : currentParts.length;
  final maxLen = len < 3 ? 3 : len;
  for (var i = 0; i < maxLen; i++) {
    final latestPart = i < latestParts.length ? latestParts[i] : 0;
    final currentPart = i < currentParts.length ? currentParts[i] : 0;
    if (latestPart != currentPart) return latestPart.compareTo(currentPart);
  }
  return 0;
}
