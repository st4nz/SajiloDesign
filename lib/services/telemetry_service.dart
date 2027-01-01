import 'package:flutter/foundation.dart';
import 'package:sentry_flutter/sentry_flutter.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Opt-out anonymous telemetry (crash reports + anonymous session health only).
///
/// No-op when built without `--dart-define=SENTRY_DSN=...` (tests, local dev,
/// and third-party forks send nothing). When enabled with a DSN, Sentry is
/// configured with PII, tracing, replays, screenshots, view hierarchy, and
/// breadcrumbs all turned off so only crash reports and anonymous active-user
/// session counts leave the device.
class TelemetryService {
  static const _key = 'telemetry_enabled_v1';

  /// Build-time DSN injected via `--dart-define=SENTRY_DSN=...`.
  static const String dsn = String.fromEnvironment('SENTRY_DSN');

  /// Whether a build-time DSN was provided.
  static bool get isConfigured => dsn.isNotEmpty;

  /// Live preference observed by the More → Preferences toggle.
  /// Defaults to `true` (opt-out) as documented in the Privacy Policy.
  static final ValueNotifier<bool> enabled = ValueNotifier<bool>(true);

  /// Loads the persisted toggle value from `shared_preferences`.
  static Future<bool> load() async {
    final prefs = await SharedPreferences.getInstance();
    final value = prefs.getBool(_key) ?? true;
    enabled.value = value;
    return value;
  }

  /// Persists the toggle value and immediately starts or closes Sentry.
  static Future<void> setEnabled(bool next) async {
    enabled.value = next;
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_key, next);
    if (!isConfigured) return;
    if (next) {
      if (!Sentry.isEnabled) {
        await _initSentry();
      }
    } else if (Sentry.isEnabled) {
      await Sentry.close();
    }
  }

  /// Starts [appRunner] wrapped in Sentry when configured and opted in;
  /// otherwise runs [appRunner] directly with zero extra startup work.
  static Future<void> runAppGuarded(AppRunner appRunner) async {
    if (!isConfigured) {
      appRunner();
      return;
    }
    final isEnabled = await load();
    if (!isEnabled) {
      appRunner();
      return;
    }
    await _initSentry(appRunner: appRunner);
  }

  static Future<void> _initSentry({AppRunner? appRunner}) {
    return SentryFlutter.init(
      (options) {
        options.dsn = dsn;
        options.environment = kReleaseMode ? 'production' : 'debug';

        // Strict anonymous mode: crashes + session health (unique users) only.
        options.sendDefaultPii = false;
        options.enableAutoSessionTracking = true;
        options.enableNativeCrashHandling = true;

        // Disable all extra telemetry signals.
        options.tracesSampleRate = null;
        options.enableAutoPerformanceTracing = false;
        options.attachScreenshot = false;
        options.attachViewHierarchy = false;
        options.enableUserInteractionBreadcrumbs = false;
        options.enableAppLifecycleBreadcrumbs = false;
        options.enableBrightnessChangeBreadcrumbs = false;
        options.enableTextScaleChangeBreadcrumbs = false;
        options.enableMemoryPressureBreadcrumbs = false;
        options.maxBreadcrumbs = 0;
        options.replay.sessionSampleRate = 0;
        options.replay.onErrorSampleRate = 0;

        options.beforeSend = (event, hint) => enabled.value ? event : null;
      },
      appRunner: appRunner,
    );
  }
}
