import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../services/update_service.dart';

/// Parses GitHub release Markdown into structured, human-readable sections
/// (strips `###`, `**bold:**`, and trailing `(abcdef1)` commit hashes).
List<({String? heading, List<String> items})> parseReleaseNotes(String raw) {
  final sections = <({String? heading, List<String> items})>[];
  String? currentHeading;
  var currentItems = <String>[];

  void flush() {
    if (currentItems.isNotEmpty) {
      sections.add((heading: currentHeading, items: currentItems));
      currentItems = <String>[];
    }
  }

  for (final rawLine in raw.split('\n')) {
    final line = rawLine.trim();
    if (line.isEmpty) continue;
    if (line.startsWith('#')) {
      flush();
      currentHeading = line.replaceFirst(RegExp(r'^#+\s*'), '').trim();
      continue;
    }
    var cleaned = line.replaceFirst(RegExp(r'^[-*]\s+'), '');
    cleaned = cleaned.replaceAllMapped(
      RegExp(r'^\*\*([^*:]+):?\*\*:?\s*'),
      (m) => '',
    );
    cleaned = cleaned.replaceAll('**', '');
    cleaned = cleaned.replaceFirst(RegExp(r'\s*\([0-9a-f]{7,40}\)$'), '');
    cleaned = cleaned.trim();
    if (cleaned.isNotEmpty) {
      currentItems.add(cleaned);
    }
  }
  flush();
  return sections;
}

/// Startup update check: silent when up to date, a compact scrollable dialog
/// when a newer APK is published on GitHub Releases.
class UpdatePrompt {
  UpdatePrompt._();

  static bool _showing = false;

  /// Checks GitHub Releases for a newer APK. Returns `true` when an update
  /// prompt was shown, or `false` when already up to date / unavailable.
  static Future<bool> checkAndShow(
    BuildContext context, {
    bool manual = false,
  }) async {
    if (_showing) return false;
    _showing = true;
    try {
      final update = await UpdateService.check(force: manual);
      if (update == null || !context.mounted) return false;

      final accepted = await showDialog<bool>(
        context: context,
        builder: (_) => _UpdateDialog(update: update),
      );
      if (accepted == false) {
        // "Later": snooze update reminders for 5 hours.
        await UpdateService.snooze(UpdateService.laterSnooze);
        return true;
      }
      if (accepted != true || !context.mounted) return true;
      await _downloadAndInstall(context, update);
      return true;
    } finally {
      _showing = false;
    }
  }

  static Future<void> _downloadAndInstall(
    BuildContext context,
    AppUpdate update,
  ) async {
    final progress = ValueNotifier<double?>(null);
    final navigator = Navigator.of(context, rootNavigator: true);
    var dialogClosed = false;
    // Close the progress dialog exactly once: popping a second time would
    // pop the app shell behind it and leave a blank screen.
    void closeDialog() {
      if (dialogClosed) return;
      dialogClosed = true;
      navigator.pop();
    }

    unawaited(
      showDialog<void>(
        context: context,
        barrierDismissible: false,
        builder: (_) => PopScope(
          canPop: false,
          child: _DownloadDialog(progress: progress, version: update.version),
        ),
      ),
    );
    try {
      final apk = await UpdateService.download(
        update,
        onProgress: (value) => progress.value = value,
      );
      closeDialog();
      final status = await UpdateService.install(apk);
      if (status == 'permission' && context.mounted) {
        await GlassDialog.show<void>(
          context: context,
          title: 'Allow app installs',
          message:
              'Enable "Install unknown apps" for SajiloDesign in Settings, then tap Update again.',
          actions: [
            GlassDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      }
    } catch (error) {
      closeDialog();
      if (context.mounted) {
        final msg = '$error';
        await GlassDialog.show<void>(
          context: context,
          title: 'Update failed',
          message: msg.contains('conflict')
              ? 'Signature mismatch with your installed version. Back up anything important, uninstall the old app once, and install this release.'
              : msg,
          actions: [
            GlassDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      }
    } finally {
      progress.dispose();
    }
  }
}

class _UpdateDialog extends StatelessWidget {
  const _UpdateDialog({required this.update});

  final AppUpdate update;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final isDark = theme.brightness == Brightness.dark;
    final sections = parseReleaseNotes(update.notes);

    return Dialog(
      backgroundColor: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(22, 22, 22, 18),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text(
                    'Update available',
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.w700,
                      color: scheme.onSurface,
                    ),
                  ),
                ),
                Container(
                  padding: const EdgeInsets.symmetric(
                    horizontal: 10,
                    vertical: 4,
                  ),
                  decoration: BoxDecoration(
                    color: scheme.primary.withValues(
                      alpha: isDark ? 0.2 : 0.1,
                    ),
                    borderRadius: BorderRadius.circular(999),
                  ),
                  child: Text(
                    'v${update.version}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.w700,
                      color: scheme.primary,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Text(
              'What\'s new in this release:',
              style: theme.textTheme.bodySmall?.copyWith(
                color: scheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            ConstrainedBox(
              constraints: const BoxConstraints(maxHeight: 280),
              child: sections.isEmpty
                  ? Text(
                      'A newer version of SajiloDesign is available.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: scheme.onSurfaceVariant,
                      ),
                    )
                  : SingleChildScrollView(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          for (var s = 0; s < sections.length; s++) ...[
                            if (s > 0) const SizedBox(height: 12),
                            if (sections[s].heading != null) ...[
                              Text(
                                sections[s].heading!,
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w700,
                                  color: scheme.onSurface,
                                ),
                              ),
                              const SizedBox(height: 6),
                            ],
                            for (final item in sections[s].items)
                              Padding(
                                padding: const EdgeInsets.only(bottom: 5),
                                child: Row(
                                  crossAxisAlignment: CrossAxisAlignment.start,
                                  children: [
                                    Padding(
                                      padding: const EdgeInsets.only(
                                        top: 7,
                                        right: 8,
                                      ),
                                      child: SizedBox(
                                        width: 4,
                                        height: 4,
                                        child: DecoratedBox(
                                          decoration: BoxDecoration(
                                            color: scheme.primary,
                                            shape: BoxShape.circle,
                                          ),
                                        ),
                                      ),
                                    ),
                                    Expanded(
                                      child: Text(
                                        item,
                                        style: TextStyle(
                                          fontSize: 13,
                                          height: 1.4,
                                          color: scheme.onSurfaceVariant,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                          ],
                        ],
                      ),
                    ),
            ),
            const SizedBox(height: 18),
            Row(
              children: [
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.surfaceContainerHighest,
                      foregroundColor: scheme.onSurface,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(false),
                    child: const Text(
                      'Later',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.primary,
                      foregroundColor: scheme.onPrimary,
                      elevation: 0,
                      padding: const EdgeInsets.symmetric(vertical: 13),
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(999),
                      ),
                    ),
                    onPressed: () => Navigator.of(context).pop(true),
                    child: const Text(
                      'Update',
                      style: TextStyle(fontWeight: FontWeight.w600),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

class _DownloadDialog extends StatelessWidget {
  const _DownloadDialog({required this.progress, required this.version});

  final ValueNotifier<double?> progress;
  final String version;

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text('Downloading $version'),
      content: ValueListenableBuilder<double?>(
        valueListenable: progress,
        builder: (context, value, _) => Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            LinearProgressIndicator(value: value),
            const SizedBox(height: 12),
            Text(
              value == null
                  ? 'Starting download…'
                  : '${(value * 100).round()}%',
            ),
          ],
        ),
      ),
    );
  }
}
