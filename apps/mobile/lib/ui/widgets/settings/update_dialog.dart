part of '../settings_sheet.dart';

extension _SettingsUpdateDialog on _SettingsSheetState {
  void _showUpdateErrorDialog(BuildContext context, String error) {
    unawaited(showDialog<void>(
      context: context,
      builder: (ctx) => AlertDialog(
        backgroundColor: MinarTheme.surfaceSolid,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(20),
          side: const BorderSide(color: MinarTheme.borderFaint),
        ),
        title: Text(widget.controller.strings.updateCheckFailed,
            style: const TextStyle(
                color: MinarTheme.textPrimary,
                fontSize: 16,
                fontWeight: FontWeight.bold)),
        content: Text(
          '$error\n\nYou can manually check releases at:\ngithub.com/liondepierre/Minar/releases',
          style: const TextStyle(
              color: MinarTheme.textSecondary, fontSize: 12.5, height: 1.45),
        ),
        actions: [
          TextButton(
            onPressed: () {
              Navigator.pop(ctx);
              _openUrl('https://github.com/liondepierre/Minar/releases');
            },
            style: TextButton.styleFrom(foregroundColor: MinarTheme.goldWarm),
            child: Text(widget.controller.strings.openGithub),
          ),
          TextButton(
            onPressed: () => Navigator.pop(ctx),
            style:
                TextButton.styleFrom(foregroundColor: MinarTheme.textSecondary),
            child: Text(widget.controller.strings.dismiss),
          ),
        ],
      ),
    ));
  }

  Future<void> _checkForUpdates(BuildContext context) async {
    var isPlayStore = _isPlayStore;
    var allowSelfUpdate = _allowSelfUpdate;
    if (_appVersion == '...') {
      try {
        final metadata = await _updateService.getInstalledMetadata();
        isPlayStore = (metadata['isPlayStore'] as bool?) ?? false;
        allowSelfUpdate =
            (metadata['allowSelfUpdate'] as bool?) ?? !isPlayStore;
      } catch (_) {}
    }

    if (isPlayStore || !allowSelfUpdate) {
      await _openPlayStoreListing();
      return;
    }

    if (!context.mounted) return;
    unawaited(showDialog<void>(
      context: context,
      barrierDismissible: false,
      builder: (ctx) => Center(
        child: Card(
          color: MinarTheme.surfaceSolid,
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 18),
            child: Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    strokeWidth: 2,
                    valueColor: AlwaysStoppedAnimation(MinarTheme.goldWarm),
                  ),
                ),
                const SizedBox(width: 16),
                Text(widget.controller.strings.checkingGithub,
                    style: const TextStyle(
                        color: MinarTheme.textPrimary, fontSize: 13.5)),
              ],
            ),
          ),
        ),
      ),
    ));

    try {
      final updateResult = await _updateService.checkForUpdate();

      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();

      final latestTag = updateResult.release.version;
      final releaseUrl = updateResult.release.releaseUrl;
      final body = updateResult.release.notes;
      final apkUrl = updateResult.release.apkUrl;
      final isNewer = updateResult.isUpdateAvailable;

      if (!context.mounted) return;

      String? cachedApkPath;
      try {
        final cacheDir = await _updateService.getCacheDir();
        if (isNewer && cacheDir != null) {
          final candidate = await _updateService.cachedApk(
              Directory(cacheDir), updateResult.release);
          if (candidate != null &&
              await _updateService.validateApk(
                filePath: candidate.path,
                version: latestTag,
              )) {
            cachedApkPath = candidate.path;
          }
        }
      } catch (_) {}

      if (!context.mounted) return;

      bool isDownloading = false;
      double downloadProgress = 0.0;
      bool isDownloaded = cachedApkPath != null;
      String? downloadedPath = cachedApkPath;
      String? downloadError;
      unawaited(showDialog<void>(
        context: context,
        builder: (ctx) {
          return StatefulBuilder(
            builder: (ctx, setDialogState) {
              Future<void> triggerInstallOnly() async {
                if (downloadedPath == null) return;
                _setUpdating(true);
                try {
                  final canInstall =
                      await _updateService.canRequestPackageInstalls();
                  if (!ctx.mounted) return;
                  if (!canInstall) {
                    setDialogState(() {
                      downloadError =
                          widget.controller.strings.installPermissionNeeded;
                    });
                    await _updateService.openInstallPermissionSettings();
                    return;
                  }
                  final launched = await _updateService.installApk(
                    filePath: downloadedPath!,
                    version: latestTag,
                  );
                  if (launched != true && ctx.mounted) {
                    setDialogState(() {
                      downloadError =
                          widget.controller.strings.installPermissionNeeded;
                    });
                  }
                } catch (e) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    downloadError =
                        widget.controller.strings.installError(e.toString());
                  });
                }
              }

              Future<void> startDownloadAndInstall() async {
                final targetApkUrl = apkUrl;
                if (targetApkUrl == null) return;
                _setUpdating(true);
                setDialogState(() {
                  isDownloading = true;
                  downloadProgress = 0.0;
                  downloadError = null;
                });

                try {
                  final cacheDir = await _updateService.getCacheDir();
                  if (cacheDir == null) throw StateError('Cache unavailable');
                  final file = await _updateService.downloadApk(
                    Directory(cacheDir),
                    updateResult.release,
                    onProgress: (progress) {
                      if (ctx.mounted) {
                        setDialogState(() => downloadProgress = progress ?? 0);
                      }
                    },
                  );
                  final valid = await _updateService.validateApk(
                    filePath: file.path,
                    version: latestTag,
                  );
                  if (valid != true) {
                    await file.delete();
                    throw StateError(
                        'APK package, version, or signature does not match');
                  }
                  if (!ctx.mounted) return;
                  downloadedPath = file.path;
                  setDialogState(() {
                    isDownloading = false;
                    isDownloaded = true;
                    downloadProgress = 1.0;
                  });

                  // Trigger install
                  await triggerInstallOnly();
                } catch (e) {
                  if (!ctx.mounted) return;
                  setDialogState(() {
                    isDownloading = false;
                    downloadError =
                        '${widget.controller.strings.downloadError}\n${e is UpdateCheckException ? e.message : e.toString()}';
                  });
                }
              }

              return MediaQuery(
                data: MediaQuery.of(ctx).copyWith(
                  textScaler: TextScaler.linear(widget.controller.zoomScale),
                ),
                child: AlertDialog(
                  backgroundColor: MinarTheme.surfaceSolid,
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(20),
                    side: const BorderSide(color: MinarTheme.borderFaint),
                  ),
                  title: Row(
                    children: [
                      Container(
                        padding: const EdgeInsets.all(8),
                        decoration: BoxDecoration(
                          color: MinarTheme.surfaceSubtle,
                          borderRadius: BorderRadius.circular(10),
                        ),
                        child: Icon(
                          isNewer
                              ? Icons.system_update_rounded
                              : Icons.check_circle_outline_rounded,
                          color: isNewer
                              ? MinarTheme.goldWarm
                              : MinarTheme.textSecondary,
                          size: 22,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Text(
                        isNewer
                            ? widget.controller.strings.updateAvailable
                            : widget.controller.strings.upToDate,
                        style: const TextStyle(
                          color: MinarTheme.textPrimary,
                          fontSize: 17,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                  content: Column(
                    mainAxisSize: MainAxisSize.min,
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        isNewer
                            ? widget.controller.strings.updateAvailableMessage(
                                latestTag,
                                updateResult.installedVersion,
                              )
                            : widget.controller.strings.upToDateMessage(
                                updateResult.installedVersion,
                              ),
                        style: TextStyle(
                          color: isNewer
                              ? MinarTheme.textPrimary
                              : MinarTheme.textSecondary,
                          fontSize: 13.5,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      const SizedBox(height: 10),
                      if (isDownloading) ...[
                        const SizedBox(height: 6),
                        LinearProgressIndicator(
                          value: downloadProgress > 0 ? downloadProgress : null,
                          backgroundColor: MinarTheme.surfaceSubtle,
                          valueColor:
                              AlwaysStoppedAnimation(MinarTheme.goldWarm),
                          borderRadius: BorderRadius.circular(4),
                          minHeight: 6,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          '${(downloadProgress * 100).toInt()}% • ${widget.controller.strings.downloadingUpdate}',
                          style: TextStyle(
                            color: MinarTheme.goldLight,
                            fontSize: 12.5,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                        const SizedBox(height: 6),
                      ] else if (isDownloaded) ...[
                        const SizedBox(height: 6),
                        Row(
                          children: [
                            Icon(Icons.check_circle_rounded,
                                color: MinarTheme.goldWarm, size: 18),
                            const SizedBox(width: 8),
                            Expanded(
                              child: Text(
                                widget.controller.strings.downloadComplete,
                                style: TextStyle(
                                  color: MinarTheme.goldWarm,
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ),
                          ],
                        ),
                        const SizedBox(height: 6),
                      ] else ...[
                        Text(
                          isNewer && body.isNotEmpty
                              ? (body.length > 250
                                  ? '${body.substring(0, 250)}...'
                                  : body)
                              : """• Local timing engine active
• Native home screen widgets synchronized
• Battery-efficient offline timetable loaded
• GitHub: liondepierre/Minar""",
                          style: const TextStyle(
                            color: MinarTheme.textSecondary,
                            fontSize: 12,
                            height: 1.45,
                          ),
                        ),
                      ],
                      if (downloadError != null) ...[
                        const SizedBox(height: 8),
                        Text(
                          downloadError!,
                          style: const TextStyle(
                            color: Colors.redAccent,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ],
                  ),
                  actions: [
                    if (isNewer)
                      TextButton(
                        onPressed: () => _openUrl(apkUrl ?? releaseUrl),
                        style: TextButton.styleFrom(
                            foregroundColor: MinarTheme.textSecondary),
                        child: const Text('GitHub',
                            style: TextStyle(fontSize: 12)),
                      ),
                    if (isNewer && apkUrl != null)
                      if (isDownloaded)
                        TextButton(
                          onPressed: triggerInstallOnly,
                          style: TextButton.styleFrom(
                              foregroundColor: MinarTheme.goldWarm),
                          child: Text(widget.controller.strings.installUpdate,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        )
                      else if (!isDownloading)
                        TextButton(
                          onPressed: startDownloadAndInstall,
                          style: TextButton.styleFrom(
                              foregroundColor: MinarTheme.goldWarm),
                          child: Text(widget.controller.strings.downloadApk,
                              style:
                                  const TextStyle(fontWeight: FontWeight.bold)),
                        ),
                    TextButton(
                      onPressed: () {
                        _setUpdating(false);
                        Navigator.pop(ctx);
                      },
                      style: TextButton.styleFrom(
                        foregroundColor: isNewer
                            ? MinarTheme.textSecondary
                            : MinarTheme.goldWarm,
                      ),
                      child: Text(
                        isNewer
                            ? widget.controller.strings.later
                            : widget.controller.strings.ok,
                        style: const TextStyle(fontWeight: FontWeight.w600),
                      ),
                    ),
                  ],
                ),
              );
            },
          );
        },
      ).then((_) {
        _setUpdating(false);
      }));
    } catch (error) {
      if (!context.mounted) return;
      Navigator.of(context, rootNavigator: true).pop();
      final message = error is UpdateCheckException
          ? error.message
          : widget.controller.strings.couldNotReachGithub;
      _showUpdateErrorDialog(context, message);
    }
  }
}
