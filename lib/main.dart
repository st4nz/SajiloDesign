import 'dart:async';

import 'package:flutter/material.dart';

import 'icons/phosphor_icons.dart';

import 'data/catalog.dart';
import 'models/draft.dart';
import 'screens/canvas_screen.dart';
import 'screens/drafts_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'services/draft_store.dart';
import 'services/font_store.dart';
import 'widgets/app_bottom_bar.dart';

ThemeData _buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  const red = Color(0xFFD62828);
  const brightRed = Color(0xFFE63946);
  const surface = Color(0xFFF7F8FA);
  const ink = Color(0xFF0E1318);
  const mutedInk = Color(0xFF5B616E);
  const chipBg = Color(0xFFEDF0F5);
  const hairline = Color(0xFFE1E4EA);

  final scheme = ColorScheme.fromSeed(
    seedColor: red,
    brightness: brightness,
  ).copyWith(
    primary: red,
    onPrimary: Colors.white,
    secondary: brightRed,
    onSecondary: Colors.white,
    tertiary: const Color(0xFF9B1C1C),
    surface: isDark ? const Color(0xFF14161A) : surface,
    onSurface: isDark ? const Color(0xFFF4F6F9) : ink,
    onSurfaceVariant: isDark ? const Color(0xFFA0A7B4) : mutedInk,
    surfaceContainerHighest: isDark ? const Color(0xFF23272F) : chipBg,
    outlineVariant: isDark ? const Color(0xFF2F343E) : hairline,
  );
  return ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: scheme.surface,
    dividerColor: scheme.outlineVariant,
    textTheme: (isDark ? ThemeData.dark() : ThemeData.light()).textTheme.copyWith(
      headlineLarge: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.6, color: scheme.onSurface),
      headlineMedium: TextStyle(fontWeight: FontWeight.w800, letterSpacing: -0.4, color: scheme.onSurface),
      headlineSmall: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.3, color: scheme.onSurface),
      titleLarge: TextStyle(fontWeight: FontWeight.w700, letterSpacing: -0.2, color: scheme.onSurface),
      bodyLarge: TextStyle(fontWeight: FontWeight.w400, height: 1.4, color: scheme.onSurface),
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: isDark ? const Color(0xFF1B1E24) : Colors.white,
      foregroundColor: scheme.onSurface,
      surfaceTintColor: Colors.transparent,
      centerTitle: false,
      titleTextStyle: TextStyle(
        fontSize: 19,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        letterSpacing: -0.2,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF1D2026) : Colors.white,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: scheme.outlineVariant),
      ),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF1D2026) : Colors.white,
      border: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      enabledBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.outlineVariant),
      ),
      focusedBorder: OutlineInputBorder(
        borderRadius: BorderRadius.circular(12),
        borderSide: BorderSide(color: scheme.primary, width: 1.5),
      ),
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        elevation: 0,
        backgroundColor: scheme.primary,
        foregroundColor: scheme.onPrimary,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(10)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
        textStyle: const TextStyle(fontWeight: FontWeight.w700),
      ),
    ),
    bottomSheetTheme: BottomSheetThemeData(
      backgroundColor: isDark ? const Color(0xFF1D2026) : Colors.white,
      surfaceTintColor: Colors.transparent,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(18)),
      ),
    ),
  );
}

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  await FontStore.loadAll();
  runApp(const DesignMakerApp());
}

class DesignMakerApp extends StatelessWidget {
  const DesignMakerApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'SajiloDesign',
      debugShowCheckedModeBanner: false,
      theme: _buildTheme(Brightness.light),
      themeMode: ThemeMode.light,
      home: const AppShell(),
    );
  }
}

/// Bottom-bar navigation: Home · Search · Create (+) · Library · Drafts.
class AppShell extends StatefulWidget {
  const AppShell({super.key});

  @override
  State<AppShell> createState() => _AppShellState();
}

class _AppShellState extends State<AppShell> {
  int _tab = 0; // 0=Home, 1=Search, 2=Library, 3=Drafts
  List<Draft> _drafts = const [];

  @override
  void initState() {
    super.initState();
    _loadDrafts();
    unawaited(FontStore.loadAll());
  }

  Future<void> _loadDrafts() async {
    final drafts = await DraftStore.load();
    if (!mounted) return;
    setState(() => _drafts = drafts);
  }

  Future<void> _createDesign({
    required String title,
    required int width,
    required int height,
    TemplateItem? template,
  }) async {
    final baseId = DateTime.now().microsecondsSinceEpoch;
    var counter = 0;
    final built = template?.buildElements?.call(
          width.toDouble(),
          height.toDouble(),
          () => '${baseId}_${counter++}',
        ) ??
        const [];
    final draft = Draft(
      id: baseId.toString(),
      title: title,
      width: width,
      height: height,
      createdAt: DateTime.now(),
      backgroundColor: template?.backgroundColor ?? const Color(0xFFFFFFFF),
      elements: built,
    );
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.save(_drafts);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _loadDrafts();
    if (!mounted) return;
    setState(() => _tab = 3); // land on Drafts after leaving the canvas
  }

  void _showCreateSheet() {
    showModalBottomSheet<void>(
      context: context,
      builder: (context) => SafeArea(
        child: ListView(
          shrinkWrap: true,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
              child: Text(
                'Create a design',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            for (final preset in canvasPresets)
              ListTile(
                leading: const Icon(PhosphorIconsRegular.imageSquare),
                title: Text(preset.name),
                subtitle: Text(preset.sizeLabel),
                trailing: const Icon(PhosphorIconsRegular.caretRight, size: 16),
                onTap: () {
                  Navigator.of(context).pop();
                  unawaited(
                    _createDesign(
                      title: preset.name,
                      width: preset.width,
                      height: preset.height,
                    ),
                  );
                },
              ),
            const SizedBox(height: 8),
          ],
        ),
      ),
    );
  }

  Future<void> _deleteDraft(Draft draft) async {
    setState(() => _drafts = _drafts.where((d) => d.id != draft.id).toList());
    await DraftStore.save(_drafts);
  }

  Future<void> _openDraft(Draft draft) async {
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
    await _loadDrafts();
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          HomeScreen(
            onUseTemplate: (template) => unawaited(
              _createDesign(
                title: template.name,
                width: template.width,
                height: template.height,
                template: template,
              ),
            ),
            onCreate: _showCreateSheet,
            onOpenTemplates: () => setState(() => _tab = 1),
          ),
          SearchScreen(
            onUseTemplate: (template) => unawaited(
              _createDesign(
                title: template.name,
                width: template.width,
                height: template.height,
                template: template,
              ),
            ),
          ),
          LibraryScreen(onShowTemplates: () => setState(() => _tab = 0)),
          DraftsScreen(
            drafts: _drafts,
            onCreate: _showCreateSheet,
            onOpen: (draft) => unawaited(_openDraft(draft)),
            onDelete: (draft) => unawaited(_deleteDraft(draft)),
          ),
        ],
      ),
      bottomNavigationBar: AppBottomBar(
        selectedIndex: _tab,
        onSelect: (index) => setState(() => _tab = index),
        onCreate: _showCreateSheet,
      ),
    );
  }
}
