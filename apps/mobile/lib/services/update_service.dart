import 'dart:convert';

import 'package:flutter/services.dart';
import 'package:http/http.dart' as http;

class MinarRelease {
  const MinarRelease({
    required this.version,
    required this.build,
    required this.releaseUrl,
    required this.notes,
    this.apkUrl,
  });

  final String version;
  final int build;
  final String releaseUrl;
  final String notes;
  final String? apkUrl;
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

  bool get isUpdateAvailable =>
      _isVersionNewer(release.version, installedVersion) ||
      (release.version == installedVersion && release.build > installedBuild);
}

class UpdateService {
  UpdateService({http.Client? client}) : _client = client ?? http.Client();

  static const _systemChannel = MethodChannel('com.minar.app/system');
  final http.Client _client;

  Future<Map<String, dynamic>> getInstalledMetadata() async {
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
    final installedVersion = (metadata['version'] as String?)?.trim();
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

    final releaseUrl = (json['html_url'] as String?)?.trim().isNotEmpty == true
        ? json['html_url'] as String
        : 'https://github.com/liondepierre/Minar/releases';
    final notes = (json['body'] as String?)?.trim() ?? '';

    String? apkUrl;
    final assets = json['assets'];
    if (assets is List) {
      for (final asset in assets) {
        if (asset is! Map) continue;
        final name = (asset['name'] as String?)?.toLowerCase() ?? '';
        final downloadUrl = asset['browser_download_url'] as String?;
        if (name.endsWith('.apk') && downloadUrl != null) {
          apkUrl = downloadUrl;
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
      ),
    );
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

bool _isVersionNewer(String latest, String current) {
  final latestParts = latest.split('.').map(int.parse).toList();
  final currentParts = current.split('.').map(int.parse).toList();
  for (var i = 0; i < 3; i++) {
    final latestPart = i < latestParts.length ? latestParts[i] : 0;
    final currentPart = i < currentParts.length ? currentParts[i] : 0;
    if (latestPart != currentPart) return latestPart > currentPart;
  }
  return false;
}
