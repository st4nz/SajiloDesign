import 'dart:async';

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';

import 'icons/phosphor_icons.dart';

import 'data/catalog.dart';
import 'models/draft.dart';
import 'screens/canvas_screen.dart';
import 'screens/drafts_screen.dart';
import 'screens/home_screen.dart';
import 'screens/library_screen.dart';
import 'screens/search_screen.dart';
import 'services/draft_store.dart';
import 'widgets/app_bottom_bar.dart';

ThemeData _buildTheme(Brightness brightness) {
  final isDark = brightness == Brightness.dark;
  final seed = const Color(0xFF5B5CE2);
  final scheme = ColorScheme.fromSeed(
    seedColor: seed,
    brightness: brightness,
    surface: isDark ? const Color(0xFF0B0B0F) : const Color(0xFFF7F7FA),
  );
  final base = ThemeData(
    useMaterial3: true,
    colorScheme: scheme,
    brightness: brightness,
    scaffoldBackgroundColor: scheme.surface,
    textTheme: GoogleFonts.interTextTheme(
      (isDark ? ThemeData.dark() : ThemeData.light()).textTheme,
    ).copyWith(
      headlineLarge: GoogleFonts.inter(fontWeight: FontWeight.w700, letterSpacing: -0.5),
      headlineMedium: GoogleFonts.inter(fontWeight: FontWeight.w700, letterSpacing: -0.4),
      headlineSmall: GoogleFonts.inter(fontWeight: FontWeight.w600, letterSpacing: -0.3),
      titleLarge: GoogleFonts.inter(fontWeight: FontWeight.w600, letterSpacing: -0.2),
      bodyLarge: GoogleFonts.inter(fontWeight: FontWeight.w400, height: 1.4),
    ),
    appBarTheme: AppBarTheme(
      elevation: 0,
      scrolledUnderElevation: 0,
      backgroundColor: Colors.transparent,
      foregroundColor: scheme.onSurface,
      centerTitle: false,
      titleTextStyle: GoogleFonts.inter(
        fontSize: 22,
        fontWeight: FontWeight.w700,
        color: scheme.onSurface,
        letterSpacing: -0.3,
      ),
    ),
    cardTheme: CardThemeData(
      elevation: 0,
      color: isDark ? const Color(0xFF16161C) : Colors.white,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(20)),
      margin: EdgeInsets.zero,
    ),
    inputDecorationTheme: InputDecorationTheme(
      filled: true,
      fillColor: isDark ? const Color(0xFF1C1C24) : const Color(0xFFF1F1F6),
      border: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      enabledBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide.none),
      focusedBorder: OutlineInputBorder(borderRadius: BorderRadius.circular(16), borderSide: BorderSide(color: scheme.primary, width: 1.5)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 14),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 14),
        textStyle: GoogleFonts.inter(fontWeight: FontWeight.w600),
      ),
    ),
    floatingActionButtonTheme: FloatingActionButtonThemeData(
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
    ),
  );
  return base;
}

void main() {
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
      darkTheme: _buildTheme(Brightness.dark),
      themeMode: ThemeMode.system,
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
  }) async {
    final draft = Draft(
      id: DateTime.now().microsecondsSinceEpoch.toString(),
      title: title,
      width: width,
      height: height,
      createdAt: DateTime.now(),
    );
    setState(() => _drafts = [draft, ..._drafts]);
    await DraftStore.save(_drafts);
    if (!mounted) return;
    await Navigator.of(
      context,
    ).push(MaterialPageRoute<void>(builder: (_) => CanvasScreen(draft: draft)));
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
              ),
            ),
          ),
          SearchScreen(
            onUseTemplate: (template) => unawaited(
              _createDesign(
                title: template.name,
                width: template.width,
                height: template.height,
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
