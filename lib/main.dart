import 'dart:async';

import 'package:flutter/foundation.dart' show kIsWeb;
import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';


import 'data/catalog.dart';
import 'models/draft.dart';
import 'models/editor_element.dart';
import 'screens/canvas_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/more_screen.dart';
import 'screens/search_screen.dart';
import 'screens/splash_screen.dart';
import 'services/brand_kit_store.dart';
import 'services/canvas_exporter.dart';
import 'services/draft_store.dart';
import 'services/font_store.dart';
import 'services/shared_media_service.dart';
import 'services/template_favorites_store.dart';
import 'services/template_interaction_store.dart';
import 'services/template_share_service.dart';
import 'services/telemetry_service.dart';
import 'services/theme_store.dart';
import 'services/trash_store.dart';
import 'services/user_templates_store.dart';
import 'services/version_store.dart';
import 'widgets/camera_roll_sheet.dart';
import 'widgets/video_element_view.dart';
import 'widgets/glass_surface.dart';
import 'widgets/template_preview.dart';
import 'widgets/update_prompt.dart';

ThemeData _buildTheme({Brightness brightness = Brightness.light}) {
  final isDark = brightness == Brightness.dark;
  const red = Color(0xFFD62828);
  const brightRed = Color(0xFFEF4444);
  final surface = isDark ? const Color(0xFF141518) : const Color(0xFFFFFFFF);
  final sheetSurface = isDark
      ? const Color(0xFF1C1D22)
      : const Color(0xFFFFFFFF);
  final softSurface = isDark
      ? const Color(0xFF23252C)
      : const Color(0xFFF3F4F6);
  final ink = isDark ? const Color(0xFFF3F4F6) : const Color(0xFF111214);
  final mutedInk = isDark ? const Color(0xFF9CA3AF) : const Color(0xFF6B7280);
  final hairline = isDark ? const Color(0xFF2B2E36) : const Color(0xFFECEEF1);

  final scheme = ColorScheme.fromSeed(
    seedColor: red,
    brightness: brightness,
  ).copyWith(
    primary: isDark ? brightRed : red,
    onPrimary: Colors.white,
    secondary: brightRed,
    onSecondary: Colors.white,
    tertiary: isDark ? const Color(0xFFFFB4B4) : const Color(0xFF8F1D1D),
    surface: surface,
    onSurface: ink,
    onSurfaceVariant: mutedInk,
    surfaceContainer: sheetSurface,
    surfaceContainerHigh: isDark ? const Color(0xFF262830) : softSurface,
    surfaceContainerHighest: softSurface,
    outlineVariant: hairline,
  );
  final baseText = (isDark
          ? ThemeData.dark().textTheme
          : ThemeData.light().textTheme);
  return ThemeData(
    useMaterial3: true,
    brightness: brightness,
    fontFamily: 'InterUI',
    // Anything Poppins lacks (Devanagari, emoji) falls back to a bundled
    // Noto face instead of the engine's missing-glyph boxes.
    fontFamilyFallback: const ['NotoSansDevanagari'],
    colorScheme: scheme,
    scaffoldBackgroundColor: scheme.surface,
    dividerColor: scheme.outlineVariant,
    // InkSparkle renders an Impeller shader that web cannot decode; the web
    // engine throws an uncaught FormatException on the first tap without this.
    splashFactory: kIsWeb ? InkRipple.splashFactory : InkSparkle.splashFactory,
    // Fade-through is lighter than the default zoom transition: no scaled
    // full-page raster during every route push.
    pageTransitionsTheme: const PageTransitionsTheme(
      builders: {TargetPlatform.android: FadeForwardsPageTransitionsBuilder()},
    ),
    textTheme: baseText.copyWith(
      headlineLarge: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 30,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.8,
        height: 1.15,
        color: scheme.onSurface,
      ),
      headlineMedium: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 25,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.6,
        height: 1.18,
        color: scheme.onSurface,
      ),
      headlineSmall: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 20,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.4,
        color: scheme.onSurface,
      ),
      titleLarge: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        letterSpacing: -0.3,
        color: scheme.onSurface,
      ),
      titleMedium: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 15,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.2,
        color: scheme.onSurface,
      ),
      titleSmall: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 13.5,
        fontWeight: FontWeight.w600,
        letterSpacing: -0.1,
        color: scheme.onSurface,
      ),
      bodyLarge: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 15,
        fontWeight: FontWeight.w400,
        height: 1.45,
        color: scheme.onSurface,
      ),
      bodyMedium: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 13.5,
        fontWeight: FontWeight.w400,
        height: 1.4,
        color: scheme.onSurface,
      ),
      bodySmall: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 12,
        fontWeight: FontWeight.w400,
        color: scheme.onSurfaceVariant,
      ),
      labelLarge: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 13,
        fontWeight: FontWeight.w600,
        color: scheme.onSurface,
      ),
      labelMedium: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 12,
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
      labelSmall: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 11,
        fontWeight: FontWeight.w500,
        color: scheme.onSurfaceVariant,
      ),
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: scheme.surface,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      systemOverlayStyle: SystemUiOverlayStyle(
        statusBarColor: Colors.transparent,
        statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
        statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
        systemStatusBarContrastEnforced: false,
      ),
      titleTextStyle: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 18,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: softSurface,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: softSurface,
      hintStyle: TextStyle(
        fontFamily: 'InterUI',
        fontSize: 13.5,
        color: scheme.onSurfaceVariant,
      ),
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide.none,
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(16),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'InterUI',
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(
        foregroundColor: scheme.onSurface,
        side: BorderSide(color: scheme.outlineVariant, width: 1.2),
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: const TextStyle(
          fontFamily: 'InterUI',
          fontWeight: FontWeight.w600,
          fontSize: 14,
        ),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: sheetSurface,
      surfaceTintColor: Colors.transparent,
      showDragHandle: true,
      dragHandleColor: isDark
          ? const Color(0xFF454954)
          : const Color(0xFFD5D8DE),
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(kAppSheetTopRadius),
        ),
      ),
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: scheme.primary,
      inactiveTrackColor: scheme.surfaceContainerHighest,
      thumbColor: scheme.primary,
      overlayColor: scheme.primary.withValues(alpha: .12),
      trackHeight: 4,
    ),
  );
}

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  unawaited(SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge));
  await TelemetryService.runAppGuarded(() {
    runApp(const DesignMakerApp());
    // Local stores warm up after the first frame so the splash paints at once
    // instead of waiting on disk and shared_preferences reads.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_warmUpStores());
    });
  });
}

Future<void> _warmUpStores() async {
  await Future.wait([
    FontStore.loadAll(),
    BrandKitStore.load(),
    ThemeStore.load(),
    TelemetryService.load(),
    LiquidGlassWidgets.initialize(),
  ]);
}

class DesignMakerApp extends StatelessWidget {
  const DesignMakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return ValueListenableBuilder<ThemeMode>(
      valueListenable: ThemeStore.mode,
      builder: (context, themeMode, _) {
        return LiquidGlassWidgets.wrap(
          adaptiveQuality: true,
          respectSystemAccessibility: true,
          brightnessResolver: Theme.maybeBrightnessOf,
          theme: const GlassThemeData.minimal(),
          child: MaterialApp(
            title: 'SajiloDesign',
            debugShowCheckedModeBanner: false,
            theme: _buildTheme(brightness: Brightness.light),
            darkTheme: _buildTheme(brightness: Brightness.dark),
            themeMode: themeMode,
            home: const SplashGate(child: AppShell()),
          ),
        );
      },
    );
  }
}

/// Bottom-bar navigation: Home · Templates · Create (+) · Library · More.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> with WidgetsBindingObserver {
  int _tab = 0; // 0=Home, 1=Templates, 2=Library, 3=More
  String _templatesCategory = 'All';
  String _templatesQuery = '';
  List<Draft> _drafts = const [];
  List<Draft> _userTemplates = const [];
  List<Draft> _trash = const [];
  Set<String> _favoriteTemplateKeys = const {};
  TemplateInteractions _interactions = TemplateInteractions.empty;

  @override
  void initState() {
    super.initState();
    unawaited(_loadInitialData());
    WidgetsBinding.instance.addObserver(this);
    SharedMediaService.listen(_openSharedMedia);
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      unawaited(UpdatePrompt.checkAndShow(context));
      unawaited(_takeInitialSharedMedia());
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    // Re-check when the app comes back: the service throttles and honours
    // the "Later" snooze, so this is cheap.
    if (state == AppLifecycleState.resumed && mounted) {
      unawaited(UpdatePrompt.checkAndShow(context));
    }
  }

  /// Loads every startup store in parallel and commits them with a single
  /// rebuild instead of five separate setState cascades.
  Future<void> _loadInitialData() async {
    final (drafts, userTemplates, trash, favorites, interactions) = await (
      DraftStore.load(),
      UserTemplatesStore.loadAll().catchError((_) => const <Draft>[]),
      TrashStore.load(),
      TemplateFavoritesStore.load().catchError((_) => <String>{}),
      TemplateInteractionStore.load().catchError(
        (_) => TemplateInteractions.empty,
      ),
    ).wait;
    if (!mounted) return;
    setState(() {
      _drafts = drafts;
      _userTemplates = userTemplates;
      _trash = trash;
      _favoriteTemplateKeys = favorites;
      _interactions = interactions;
    });
  }

  /// Reloads the two lists the editor can change in a single rebuild.
  Future<void> _reloadDraftsAndTrash() async {
    final (drafts, trash) = await (DraftStore.load(), TrashStore.load()).wait;
    if (!mounted) return;
    setState(() {
      _drafts = drafts;
      _trash = trash;
    });
  }

  Future<void> _loadDrafts() async {
    final drafts = await DraftStore.load();
    if (!mounted) return;
    setState(() => _drafts = drafts);
  }

  Future<void> _loadUserTemplates() async {
    final list = await UserTemplatesStore.loadAll();
    if (!mounted) return;
    setState(() => _userTemplates = list);
  }

  Future<void> _toggleFavoriteTemplate(TemplateItem template) async {
    final next = await TemplateFavoritesStore.toggle(
      _favoriteTemplateKeys,
      template.key,
    );
    if (!mounted) return;
    setState(() => _favoriteTemplateKeys = next);
  }

  Future<void> _createDesign({
    required String title,
    required int width,
    required int height,
    TemplateItem? template,
  }) async {
    final baseId = DateTime.now().microsecondsSinceEpoch;
    var counter = 0;
    final built =
        template?.buildElements?.call(
          width.toDouble(),
          height.toDouble(),
          () => '${baseId}_${counter++}',
        ) ??
        const [];
    final now = DateTime.now();
    final draft = Draft(
      id: baseId.toString(),
      title: title,
      width: width,
      height: height,
      createdAt: now,
      updatedAt: now,
      category: template?.category,
      backgroundColor: template?.backgroundColor ?? const Color(0xFFFFFFFF),
      elements: built,
    );
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.upsert(draft);
    if (template != null) {
      unawaited(
        TemplateInteractionStore.recordUse(template).then((next) {
          if (mounted) setState(() => _interactions = next);
        }),
      );
    }
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _reloadDraftsAndTrash();
    if (!mounted) return;
    setState(() => _tab = 2); // land on Library after leaving the canvas
  }

  Future<void> _createWithElement(String assetPath) async {
    const size = 1080;
    final elemSize = size * 0.48;
    final offset = (size - elemSize) / 2;
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final draft = Draft(
      id: id,
      title: Draft.untitledTitle,
      width: size,
      height: size,
      createdAt: now,
      updatedAt: now,
      backgroundColor: const Color(0xFFFFFFFF),
      elements: [
        EditorElement(
          id: '${id}_0',
          type: ElementType.image,
          x: offset,
          y: offset,
          width: elemSize,
          height: elemSize,
          imagePath: 'asset:$assetPath',
          imageFit: 'contain',
        ),
      ],
    );
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.upsert(draft);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _loadDrafts();
    if (!mounted) return;
    setState(() => _tab = 2);
  }

  Future<void> _openCameraRoll() async {
    final picked = await CameraRollSheet.show(context, allowVideo: true);
    if (picked == null || !mounted) return;
    await _openMediaDraft(picked);
  }

  Future<void> _takeInitialSharedMedia() async {
    try {
      final items = await SharedMediaService.takeInitial();
      if (items.isEmpty || !mounted) return;
      await _openSharedMedia(items);
    } catch (_) {
      // Sharing into the app is best-effort; never block app startup.
    }
  }

  Future<void> _openSharedMedia(List<SharedMedia> items) async {
    if (items.isEmpty || !mounted) return;
    final item = items.first;
    await _openMediaDraft(
      CameraRollSelection(
        path: item.path,
        width: item.width > 0 ? item.width : 1080,
        height: item.height > 0 ? item.height : 1080,
        title: item.title,
        isVideo: item.isVideo,
      ),
    );
  }

  Future<void> _openMediaDraft(CameraRollSelection picked) async {
    int srcW = picked.width > 0 ? picked.width : 1080;
    int srcH = picked.height > 0 ? picked.height : 1080;
    VideoProbeResult? probe;
    if (picked.isVideo) {
      probe = await VideoMetadataService.probe(picked.path, count: 6);
      if (!mounted) return;
      if (probe.width > 0 && probe.height > 0) {
        srcW = probe.width;
        srcH = probe.height;
      }
    }
    final scale = 1080.0 / (srcW > srcH ? srcW : srcH);
    final width = (srcW * scale).round().clamp(400, 1440);
    final height = (srcH * scale).round().clamp(400, 1440);
    final now = DateTime.now();
    final id = now.microsecondsSinceEpoch.toString();
    final durationMs = picked.isVideo
        ? (probe != null && probe.durationMs > 0
              ? probe.durationMs
              : (picked.durationMs > 0 ? picked.durationMs : 7000))
        : 0;
    final draft = Draft(
      id: id,
      title: Draft.untitledTitle,
      width: width,
      height: height,
      createdAt: now,
      updatedAt: now,
      backgroundColor: const Color(0xFFFFFFFF),
      elements: [
        picked.isVideo
            ? EditorElement(
                id: '${id}_0',
                type: ElementType.video,
                x: 0,
                y: 0,
                width: width.toDouble(),
                height: height.toDouble(),
                videoPath: picked.path,
                videoThumbPath:
                    probe != null && probe.thumbnails.isNotEmpty
                    ? probe.thumbnails.first
                    : null,
                videoDurationMs: durationMs,
                videoTrimEndMs: durationMs,
              )
            : EditorElement(
                id: '${id}_0',
                type: ElementType.image,
                x: 0,
                y: 0,
                width: width.toDouble(),
                height: height.toDouble(),
                imagePath: picked.path,
              ),
      ],
    );
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.upsert(draft);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _loadDrafts();
    if (!mounted) return;
    setState(() => _tab = 2);
  }

  void _showCreateSheet() {
    showAppSheet<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 8),
                child: Text(
                  'Create a design',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              for (final preset in canvasPresets)
                GlassListTile(
                  leading: const Icon(TablerIcons.photo),
                  title: Text(preset.name),
                  subtitle: Text(preset.sizeLabel),
                  trailing: GlassListTile.chevron,
                  onTap: () {
                    Navigator.of(context).pop();
                    unawaited(
                      _createDesign(
                        title: Draft.untitledTitle,
                        width: preset.width,
                        height: preset.height,
                      ),
                    );
                  },
                ),
              GlassListTile(
                leading: const Icon(TablerIcons.resize),
                title: const Text('Custom size'),
                subtitle: const Text('Width × height in px, in, cm, mm'),
                trailing: GlassListTile.chevron,
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(_showCustomSizeDialog());
                },
              ),
            ],
          ),
        ),
      ),
    );
  }

  Future<void> _showCustomSizeDialog() async {
    final result = await showDialog<(String, int, int)>(
      context: context,
      builder: (context) => const _CustomSizeDialog(),
    );
    if (result == null || !mounted) return;
    await _createDesign(title: result.$1, width: result.$2, height: result.$3);
  }

  Future<void> _renameDraft(Draft draft, String newTitle) async {
    final next = newTitle.trim();
    if (next.isEmpty || next == draft.title) return;
    await DraftStore.upsert(
      draft.copyWith(title: next, updatedAt: DateTime.now()),
    );
    await _loadDrafts();
  }

  Future<void> _duplicateDraft(Draft draft) async {
    final copy = draft.duplicate(title: '${draft.title} copy');
    await DraftStore.upsert(copy);
    await _loadDrafts();
  }

  Future<void> _shareTemplateDraft(Draft draft) async {
    try {
      await TemplateShareService.shareTemplate(draft);
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Export failed',
        message: 'Could not export "${draft.title}" as a template. ($e)',
        actions: [
          GlassDialogAction(
            label: 'OK',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }
  }

  Future<void> _importTemplate() async {
    try {
      final imported = await TemplateShareService.importFromPicker();
      if (imported == null || !mounted) return;
      final savedTemplate = await UserTemplatesStore.saveFromDraft(imported);
      final freshDraft = UserTemplatesStore.instantiateDraft(savedTemplate);
      await DraftStore.upsert(freshDraft);
      await Future.wait([_loadUserTemplates(), _loadDrafts()]);
      if (!mounted) return;
      await _openDraft(freshDraft);
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Import failed',
        message: 'Please select a valid SajiloDesign template (.json) file.',
        actions: [
          GlassDialogAction(
            label: 'OK',
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    }
  }

  Future<void> _saveAsTemplate(Draft draft) async {
    await UserTemplatesStore.saveFromDraft(draft);
    await _loadUserTemplates();
    if (!mounted) return;
    setState(() => _tab = 2);
  }

  Future<void> _useUserTemplate(Draft template) async {
    final draft = UserTemplatesStore.instantiateDraft(template);
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.upsert(draft);
    if (!mounted) return;
    await _openDraft(draft);
  }

  Future<void> _renameUserTemplate(Draft template, String nextTitle) async {
    final renamed = template.copyWith(
      title: nextTitle,
      updatedAt: DateTime.now(),
    );
    await UserTemplatesStore.upsert(renamed);
    await _loadUserTemplates();
  }

  Future<void> _deleteUserTemplate(Draft template) async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      title: 'Delete template?',
      message: 'Remove "${template.title}" from My templates?',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Delete',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true) return;
    await UserTemplatesStore.delete(template.id);
    await _loadUserTemplates();
  }

  Future<void> _deleteDraft(Draft draft) async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      title: 'Delete draft?',
      message: 'Move "${draft.title}" to Trash? You can restore it from More.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Delete',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return;
    setState(() {
      _drafts = _drafts.where((d) => d.id != draft.id).toList();
      _trash = [draft, ..._trash.where((d) => d.id != draft.id)];
    });
    await TrashStore.upsert(draft);
    await DraftStore.remove(draft.id);
  }

  Future<void> _restoreDraft(Draft draft) async {
    setState(() {
      _trash = _trash.where((d) => d.id != draft.id).toList();
      _drafts = [draft, ..._drafts.where((d) => d.id != draft.id)];
    });
    await DraftStore.upsert(draft);
    await TrashStore.remove(draft.id);
  }

  Future<void> _deleteForever(Draft draft) async {
    setState(() => _trash = _trash.where((d) => d.id != draft.id).toList());
    await TrashStore.remove(draft.id);
    await VersionStore.clear(draft.id);
  }

  Future<bool> _emptyTrash() async {
    final confirmed = await GlassDialog.show<bool>(
      context: context,
      title: 'Empty trash?',
      message: 'All deleted designs will be removed permanently.',
      actions: [
        GlassDialogAction(
          label: 'Cancel',
          onPressed: () => Navigator.of(context).pop(false),
        ),
        GlassDialogAction(
          label: 'Empty',
          isDestructive: true,
          onPressed: () => Navigator.of(context).pop(true),
        ),
      ],
    );
    if (confirmed != true || !mounted) return false;
    final ids = [for (final d in _trash) d.id];
    setState(() => _trash = const []);
    await TrashStore.clear();
    await Future.wait(ids.map(VersionStore.clear));
    return true;
  }

  Future<void> _downloadDraft(Draft draft) async {
    final overlay = Overlay.maybeOf(context);
    if (overlay == null) return;
    final key = GlobalKey();
    final previewW = 360.0;
    final previewH = previewW * (draft.height / draft.width);
    final entry = OverlayEntry(
      builder: (_) => IgnorePointer(
        child: Opacity(
          opacity: 0.001,
          child: Align(
            alignment: Alignment.topLeft,
            child: SizedBox(
              width: previewW,
              height: previewH,
              child: RepaintBoundary(
                key: key,
                child: DraftPreview(draft: draft, fullResolution: true),
              ),
            ),
          ),
        ),
      ),
    );
    overlay.insert(entry);
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          key.currentContext?.findRenderObject() as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Design preview is not ready to export.');
      }
      const options = ExportOptions(format: ExportFormat.png);
      final bytes = await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: draft.width,
        options: options,
      );
      await CanvasExporter.saveToGallery(
        title: draft.title,
        bytes: bytes,
        options: options,
      );
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Saved to Gallery',
        message: '"${draft.title}" (${draft.sizeLabel})',
        actions: [
          GlassDialogAction(
            label: 'Done',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Could not download design',
        message: '$e',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      entry.remove();
    }
  }

  Future<void> _openDraft(Draft draft) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _reloadDraftsAndTrash();
  }

  @override
  Widget build(BuildContext context) {
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final overlayStyle = SystemUiOverlayStyle(
      statusBarColor: Colors.transparent,
      statusBarIconBrightness: isDark ? Brightness.light : Brightness.dark,
      statusBarBrightness: isDark ? Brightness.dark : Brightness.light,
      systemStatusBarContrastEnforced: false,
      systemNavigationBarColor: Colors.transparent,
      systemNavigationBarIconBrightness:
          isDark ? Brightness.light : Brightness.dark,
      systemNavigationBarContrastEnforced: false,
    );
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: overlayStyle,
      child: Scaffold(
        backgroundColor: Colors.transparent,
        resizeToAvoidBottomInset: false,
        body: GlassScaffold(
        background: const GlassBackdrop(),
        body: _SmoothTabStack(
          index: _tab,
          children: [
            HomeScreen(
              drafts: _drafts,
              favoriteTemplateKeys: _favoriteTemplateKeys,
              interactions: _interactions,
              onToggleFavoriteTemplate: (template) =>
                  unawaited(_toggleFavoriteTemplate(template)),
              onUseTemplate: (template) => unawaited(
                _createDesign(
                  title: template.name,
                  width: template.width,
                  height: template.height,
                  template: template,
                ),
              ),
              onUseElement: (assetPath) =>
                  unawaited(_createWithElement(assetPath)),
              onOpenDraft: (draft) => unawaited(_openDraft(draft)),
              onRenameDraft: (draft, title) =>
                  unawaited(_renameDraft(draft, title)),
              onDownloadDraft: (draft) => unawaited(_downloadDraft(draft)),
              onDuplicateDraft: (draft) => unawaited(_duplicateDraft(draft)),
              onSaveAsTemplateDraft: (draft) =>
                  unawaited(_saveAsTemplate(draft)),
              onShareTemplateDraft: (draft) =>
                  unawaited(_shareTemplateDraft(draft)),
              onDeleteDraft: (draft) => unawaited(_deleteDraft(draft)),
              onOpenDrafts: () => setState(() => _tab = 2),
              onCreate: _showCreateSheet,
              onCreatePreset: (preset) => unawaited(
                _createDesign(
                  title: Draft.untitledTitle,
                  width: preset.width,
                  height: preset.height,
                ),
              ),
              onCreateCustom: () => unawaited(_showCustomSizeDialog()),
              onOpenTemplates: () => setState(() {
                _templatesCategory = 'All';
                _templatesQuery = '';
                _tab = 1;
              }),
              onOpenCategory: (category) => setState(() {
                _templatesCategory = category;
                _templatesQuery = '';
                _tab = 1;
              }),
              onBrowseTemplatesForPreset: (preset) => setState(() {
                _templatesCategory = 'All';
                _templatesQuery = '${preset.width}×${preset.height}';
                _tab = 1;
              }),
            ),
            SearchScreen(
              selectedCategory: _templatesCategory,
              onCategoryChanged: (category) =>
                  setState(() => _templatesCategory = category),
              searchQuery: _templatesQuery,
              onSearchQueryChanged: (query) =>
                  setState(() => _templatesQuery = query),
              favoriteTemplateKeys: _favoriteTemplateKeys,
              onToggleFavoriteTemplate: (template) =>
                  unawaited(_toggleFavoriteTemplate(template)),
              onUseTemplate: (template) => unawaited(
                _createDesign(
                  title: template.name,
                  width: template.width,
                  height: template.height,
                  template: template,
                ),
              ),
            ),
            LibraryScreen(
              drafts: _drafts,
              userTemplates: _userTemplates,
              onUseUserTemplate: (template) =>
                  unawaited(_useUserTemplate(template)),
              onRenameUserTemplate: (template, title) =>
                  unawaited(_renameUserTemplate(template, title)),
              onDeleteUserTemplate: (template) =>
                  unawaited(_deleteUserTemplate(template)),
              favoriteTemplateKeys: _favoriteTemplateKeys,
              onToggleFavoriteTemplate: (template) =>
                  unawaited(_toggleFavoriteTemplate(template)),
              onUseTemplate: (template) => unawaited(
                _createDesign(
                  title: template.name,
                  width: template.width,
                  height: template.height,
                  template: template,
                ),
              ),
              onCreate: _openCameraRoll,
              onOpen: (draft) => unawaited(_openDraft(draft)),
              onRename: (draft, title) => unawaited(_renameDraft(draft, title)),
              onDownload: (draft) => unawaited(_downloadDraft(draft)),
              onDuplicate: (draft) => unawaited(_duplicateDraft(draft)),
              onSaveAsTemplate: (draft) => unawaited(_saveAsTemplate(draft)),
              onShareTemplate: (draft) => unawaited(_shareTemplateDraft(draft)),
              onImportTemplate: () => unawaited(_importTemplate()),
              onDelete: (draft) => unawaited(_deleteDraft(draft)),
            ),
            MoreScreen(
              trash: _trash,
              onRestoreDraft: (draft) => unawaited(_restoreDraft(draft)),
              onDeleteForever: (draft) => unawaited(_deleteForever(draft)),
              onEmptyTrash: _emptyTrash,
            ),
          ],
        ),
        bottomBar: () {
          final theme = Theme.of(context);
          final isDark = theme.brightness == Brightness.dark;
          final scheme = theme.colorScheme;
          const darkDockColor = Color(0xD918191E);
          final bar = GlassTabBar.bottom(
            selectedIndex: _tab,
            onTabSelected: (index) => setState(() => _tab = index),
            iconSize: 21,
            // minimalDark uses a 12% white tint that washes out white icons
            // over bright cards, so give the dark dock a deep frosted fill.
            settings: isDark
                ? const LiquidGlassSettings(
                    thickness: 10,
                    blur: 16,
                    glassColor: darkDockColor,
                  )
                : null,
            indicatorColor: isDark ? const Color(0x2EFFFFFF) : null,
            tabs: const [
              GlassTab(
                icon: Icon(TablerIcons.home),
                activeIcon: Icon(TablerIcons.home),
                label: 'Home',
              ),
              GlassTab(
                icon: Icon(TablerIcons.layoutGrid),
                activeIcon: Icon(TablerIcons.layoutGrid),
                label: 'Templates',
              ),
              GlassTab(
                icon: Icon(TablerIcons.libraryPhoto),
                activeIcon: Icon(TablerIcons.libraryPhoto),
                label: 'Library',
              ),
              GlassTab(
                icon: Icon(TablerIcons.dots),
                activeIcon: Icon(TablerIcons.dots),
                label: 'More',
              ),
            ],
            selectedIconColor: scheme.onSurface,
            unselectedIconColor: isDark ? scheme.onSurfaceVariant : null,
            selectedLabelColor: scheme.onSurface,
            unselectedLabelColor: isDark ? scheme.onSurfaceVariant : null,
            extraButton: GlassTabBarExtraButton(
              icon: const Icon(TablerIcons.plus, size: 22),
              iconColor: scheme.onSurface,
              label: 'Create',
              onTap: () => unawaited(_openCameraRoll()),
            ),
          );
          if (!isDark) return bar;
          return GlassTheme(
            // Also tint the extra (+) button, which resolves its minimal-tier
            // surface from GlassTheme rather than GlassTabBar.settings.
            data: GlassThemeData(
              style: GlassStyle.ios27,
              light: GlassThemeVariant.minimalLight,
              dark: GlassThemeVariant.minimalDark.copyWith(
                settings: const GlassThemeSettings(
                  thickness: 10,
                  blur: 16,
                  glassColor: darkDockColor,
                ),
              ),
            ),
            child: bar,
          );
        }(),
      ),
      ),
    );
  }
}

/// Keeps all tabs mounted like [IndexedStack] while sliding the outgoing and
/// incoming tabs horizontally (left or right based on tab order) using pure
/// GPU-composited translation.
class _SmoothTabStack extends StatefulWidget {
  const _SmoothTabStack({required this.index, required this.children});

  final int index;
  final List<Widget> children;

  @override
  State<_SmoothTabStack> createState() => _SmoothTabStackState();
}

class _SmoothTabStackState extends State<_SmoothTabStack>
    with SingleTickerProviderStateMixin {
  late final AnimationController _ctrl = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 260),
    value: 1.0,
  )..addStatusListener((status) {
    if (status == AnimationStatus.completed && _prevIndex != null && mounted) {
      setState(() => _prevIndex = null);
    }
  });
  late final Animation<double> _curved = CurvedAnimation(
    parent: _ctrl,
    curve: Curves.easeOutQuart,
  );
  int? _prevIndex;
  double _direction = 1.0;

  @override
  void didUpdateWidget(covariant _SmoothTabStack oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.index != widget.index) {
      _prevIndex = oldWidget.index;
      _direction = widget.index > oldWidget.index ? 1.0 : -1.0;
      _ctrl.forward(from: 0.0);
    }
  }

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final prev = _prevIndex;
    final active = widget.index;
    final inOffset = Tween<Offset>(
      begin: Offset(_direction, 0),
      end: Offset.zero,
    ).animate(_curved);
    final outOffset = Tween<Offset>(
      begin: Offset.zero,
      end: Offset(-_direction, 0),
    ).animate(_curved);

    return ClipRect(
      child: Stack(
        fit: StackFit.expand,
        children: [
          for (var i = 0; i < widget.children.length; i++)
            Offstage(
              key: ValueKey('tab_$i'),
              offstage: i != active && i != prev,
              child: TickerMode(
                enabled: i == active || i == prev,
                child: IgnorePointer(
                  ignoring: i != active,
                  child: SlideTransition(
                    position: (i == active && prev != null)
                        ? inOffset
                        : (i == prev)
                        ? outOffset
                        : const AlwaysStoppedAnimation(Offset.zero),
                    child: RepaintBoundary(child: widget.children[i]),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }
}

/// Units supported by the custom canvas size dialog.
///
/// Physical units convert at 150 DPI, matching the built-in A4 preset
/// (210 × 297 mm → 1240 × 1754 px).
enum CanvasUnit {
  px('px', 0),
  inch('in', 2),
  cm('cm', 2),
  mm('mm', 1);

  const CanvasUnit(this.label, this.decimals);

  static const double dpi = 150.0;
  static const int minPx = 200;
  static const int maxPx = 4000;

  final String label;
  final int decimals;

  double toPx(double value) => switch (this) {
    CanvasUnit.px => value,
    CanvasUnit.inch => value * dpi,
    CanvasUnit.cm => (value / 2.54) * dpi,
    CanvasUnit.mm => (value / 25.4) * dpi,
  };

  double fromPx(double px) => switch (this) {
    CanvasUnit.px => px,
    CanvasUnit.inch => px / dpi,
    CanvasUnit.cm => (px / dpi) * 2.54,
    CanvasUnit.mm => (px / dpi) * 25.4,
  };

  String format(double value) {
    final fixed = value.toStringAsFixed(decimals);
    if (decimals == 0) return fixed;
    return fixed
        .replaceFirst(RegExp(r'0+$'), '')
        .replaceFirst(RegExp(r'\.$'), '');
  }
}

/// Owns its [TextEditingController]s so they outlive the dialog's exit
/// animation (disposing right after `showDialog` returns throws when the
/// dialog rebuilds mid-transition).
class _CustomSizeDialog extends StatefulWidget {
  const _CustomSizeDialog();

  @override
  State<_CustomSizeDialog> createState() => _CustomSizeDialogState();
}

class _CustomSizeDialogState extends State<_CustomSizeDialog> {
  final _wCtrl = TextEditingController(text: '1080');
  final _hCtrl = TextEditingController(text: '1080');
  final _titleCtrl = TextEditingController(text: Draft.untitledTitle);
  CanvasUnit _unit = CanvasUnit.px;
  double _lastWPx = 1080;
  double _lastHPx = 1080;

  static final _decimalFilter = FilteringTextInputFormatter.allow(
    RegExp(r'^\d*\.?\d*$'),
  );

  @override
  void dispose() {
    _wCtrl.dispose();
    _hCtrl.dispose();
    _titleCtrl.dispose();
    super.dispose();
  }

  double _parsePx(String text, double fallbackPx) {
    final parsed = double.tryParse(text.trim());
    if (parsed == null || parsed <= 0) return fallbackPx;
    return _unit.toPx(parsed);
  }

  void _selectUnit(CanvasUnit next) {
    if (next == _unit) return;
    final wPx = _parsePx(_wCtrl.text, _lastWPx);
    final hPx = _parsePx(_hCtrl.text, _lastHPx);
    setState(() {
      _lastWPx = wPx;
      _lastHPx = hPx;
      _unit = next;
      _wCtrl.text = next.format(next.fromPx(wPx));
      _hCtrl.text = next.format(next.fromPx(hPx));
    });
  }

  Widget _buildFieldLabel(BuildContext context, String text) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Text(
      text,
      style: TextStyle(
        fontSize: 12,
        fontWeight: FontWeight.w600,
        color: Theme.of(context).colorScheme.onSurfaceVariant,
        letterSpacing: 0.2,
      ),
    ),
  );

  InputDecoration _inputDecoration(BuildContext context, {String? hintText}) {
    final scheme = Theme.of(context).colorScheme;
    final border = OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: scheme.outlineVariant),
    );
    return InputDecoration(
      hintText: hintText,
      hintStyle: TextStyle(color: scheme.onSurfaceVariant.withValues(alpha: 0.7)),
      filled: true,
      fillColor: scheme.surfaceContainerHighest,
      isDense: true,
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 15),
      border: border,
      enabledBorder: border,
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(14),
        borderSide: BorderSide(color: scheme.onSurface, width: 1.2),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final rawW = _parsePx(_wCtrl.text, _lastWPx).round();
    final rawH = _parsePx(_hCtrl.text, _lastHPx).round();
    final clampedW = rawW.clamp(CanvasUnit.minPx, CanvasUnit.maxPx);
    final clampedH = rawH.clamp(CanvasUnit.minPx, CanvasUnit.maxPx);
    final wasClamped = rawW != clampedW || rawH != clampedH;
    final readout = wasClamped
        ? '$clampedW × $clampedH px (clamped ${CanvasUnit.minPx}–${CanvasUnit.maxPx})'
        : _unit == CanvasUnit.px
        ? '$clampedW × $clampedH px'
        : '$clampedW × $clampedH px · ${CanvasUnit.dpi.round()} DPI';

    return Dialog(
      backgroundColor: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 24),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(28),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 400),
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 28, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Custom canvas size',
                style: TextStyle(
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                  color: scheme.onSurface,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 6),
              Text(
                'Choose dimensions and unit for your design',
                style: TextStyle(fontSize: 13, color: scheme.onSurfaceVariant),
              ),
              const SizedBox(height: 24),
              _buildFieldLabel(context, 'Title'),
              TextField(
                key: const Key('custom_size_title'),
                controller: _titleCtrl,
                style: TextStyle(color: scheme.onSurface, fontSize: 15),
                cursorColor: scheme.onSurface,
                decoration: _inputDecoration(
                  context,
                  hintText: Draft.untitledTitle,
                ),
              ),
              const SizedBox(height: 22),
              _buildFieldLabel(context, 'Unit'),
              Container(
                padding: const EdgeInsets.all(4),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    for (final unit in CanvasUnit.values)
                      Expanded(
                        child: GestureDetector(
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _selectUnit(unit),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 140),
                            padding: const EdgeInsets.symmetric(vertical: 10),
                            decoration: BoxDecoration(
                              color: _unit == unit
                                  ? scheme.surface
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(10),
                              boxShadow: _unit == unit
                                  ? [
                                      BoxShadow(
                                        color: Colors.black.withValues(
                                          alpha: 0.08,
                                        ),
                                        blurRadius: 6,
                                        offset: const Offset(0, 1),
                                      ),
                                    ]
                                  : null,
                            ),
                            child: Text(
                              unit.label,
                              textAlign: TextAlign.center,
                              style: TextStyle(
                                fontSize: 13,
                                fontWeight: _unit == unit
                                    ? FontWeight.w700
                                    : FontWeight.w500,
                                color: _unit == unit
                                    ? scheme.onSurface
                                    : scheme.onSurfaceVariant,
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ),
              const SizedBox(height: 22),
              Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(context, 'Width (${_unit.label})'),
                        TextField(
                          key: const Key('custom_size_width'),
                          controller: _wCtrl,
                          inputFormatters: [_decimalFilter],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          cursorColor: scheme.onSurface,
                          decoration: _inputDecoration(context),
                          onChanged: (_) => setState(() {
                            _lastWPx = _parsePx(_wCtrl.text, _lastWPx);
                          }),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 14),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        _buildFieldLabel(context, 'Height (${_unit.label})'),
                        TextField(
                          key: const Key('custom_size_height'),
                          controller: _hCtrl,
                          inputFormatters: [_decimalFilter],
                          keyboardType: const TextInputType.numberWithOptions(
                            decimal: true,
                          ),
                          style: TextStyle(
                            color: scheme.onSurface,
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                          ),
                          cursorColor: scheme.onSurface,
                          decoration: _inputDecoration(context),
                          onChanged: (_) => setState(() {
                            _lastHPx = _parsePx(_hCtrl.text, _lastHPx);
                          }),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 11,
                ),
                decoration: BoxDecoration(
                  color: wasClamped
                      ? scheme.error.withValues(alpha: 0.08)
                      : scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(
                    color: wasClamped
                        ? scheme.error.withValues(alpha: 0.35)
                        : scheme.outlineVariant,
                  ),
                ),
                child: Row(
                  children: [
                    Icon(
                      TablerIcons.ruler,
                      size: 14,
                      color: wasClamped
                          ? scheme.error
                          : scheme.onSurfaceVariant,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        readout,
                        style: TextStyle(
                          fontSize: 12.5,
                          fontWeight: FontWeight.w500,
                          color: wasClamped ? scheme.error : scheme.onSurface,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
              const SizedBox(height: 28),
              Row(
                children: [
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: TextButton(
                        onPressed: () => Navigator.of(context).pop(),
                        style: TextButton.styleFrom(
                          backgroundColor: scheme.surfaceContainerHighest,
                          foregroundColor: scheme.onSurface,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Cancel',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: SizedBox(
                      height: 48,
                      child: FilledButton(
                        onPressed: () {
                          final title = _titleCtrl.text.trim().isEmpty
                              ? Draft.untitledTitle
                              : _titleCtrl.text.trim();
                          Navigator.of(context).pop((title, clampedW, clampedH));
                        },
                        style: FilledButton.styleFrom(
                          backgroundColor: theme.colorScheme.primary,
                          foregroundColor: Colors.white,
                          shape: RoundedRectangleBorder(
                            borderRadius: BorderRadius.circular(14),
                          ),
                        ),
                        child: const Text(
                          'Create',
                          style: TextStyle(
                            fontSize: 15,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }
}
