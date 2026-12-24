import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../services/update_service.dart';

/// Startup update check: silent when up to date, a popup when a newer APK
/// is published on GitHub Releases.
class UpdatePrompt {
  UpdatePrompt._();

  static Future<void> checkAndShow(
    BuildContext context, {
    bool manual = false,
  }) async {
    final update = await UpdateService.check(force: manual);
    if (!context.mounted) return;
    if (update == null) {
      if (manual) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('You\'re on the latest version.')),
        );
      }
      return;
    }

    final accepted = await GlassDialog.show<bool>(
      context: context,
      title: 'Update available',
      message:
          'Version ${update.version} is ready to install.\n\n'
          '${update.notes.isEmpty ? 'A newer version of SajiloDesign is available.' : update.notes}',
      actions: [
        GlassDialogAction(
          label: 'Later',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Update',
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (accepted != true) {
      // "Later": don't nag, but remind again after a day.
      await UpdateService.snooze(const Duration(hours: 24));
      return;
    }
    if (!context.mounted) return;
    await _downloadAndInstall(context, update);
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
      await UpdateService.install(apk);
    } catch (error) {
      closeDialog();
      if (context.mounted) {
        ScaffoldMessenger.of(context)
            .showSnackBar(SnackBar(content: Text('Update failed: $error')));
      }
    } finally {
      progress.dispose();
    }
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
