import 'dart:io';
import 'dart:ui' show lerpDouble;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:package_info_plus/package_info_plus.dart';
import 'package:path_provider/path_provider.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../data/catalog.dart';
import '../models/draft.dart';
import '../services/brand_kit_store.dart';
import '../services/font_store.dart';
import '../services/template_suggestions.dart';
import '../services/theme_store.dart';
import '../widgets/draft_options_sheet.dart';
import '../widgets/element_image.dart';
import '../widgets/empty_state_view.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';
import '../widgets/update_prompt.dart';
import 'more/brand_kit_page.dart';

part 'more/more_headers.dart';
part 'more/more_pages.dart';

/// Minimalist, card-free More hub matching SajiloDesign's visual language:
/// soft backdrop, scroll-morphing headers, black icons/text, and hairlines.
class MoreScreen extends StatefulWidget {
  const MoreScreen({
    super.key,
    required this.trash,
    required this.onRestoreDraft,
    required this.onDeleteForever,
    required this.onEmptyTrash,
  });

  final List<Draft> trash;
  final ValueChanged<Draft> onRestoreDraft;
  final ValueChanged<Draft> onDeleteForever;
  final Future<bool> Function() onEmptyTrash;

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  final _scrollCtrl = ScrollController();
  List<File> _uploads = const [];
  String _versionLabel = '';

  @override
  void initState() {
    super.initState();
    _loadUploads();
    _loadVersion();
  }

  @override
  void dispose() {
    _scrollCtrl.dispose();
    super.dispose();
  }

  Future<void> _loadVersion() async {
    try {
      final info = await PackageInfo.fromPlatform();
      if (!mounted) return;
      setState(() => _versionLabel = 'v${info.version}');
    } catch (_) {
      // Best-effort outside real devices (e.g., widget tests).
    }
  }

  Future<void> _loadUploads() async {
    try {
      final base = await getApplicationDocumentsDirectory();
      final dir = Directory('${base.path}/uploads');
      if (!await dir.exists()) {
        if (mounted && _uploads.isNotEmpty) {
          setState(() => _uploads = const []);
        }
        return;
      }
      final files = <(File, DateTime)>[];
      await for (final entity in dir.list()) {
        if (entity is! File) continue;
        files.add((entity, await entity.lastModified()));
      }
      files.sort((a, b) => b.$2.compareTo(a.$2));
      if (!mounted) return;
      setState(() => _uploads = [for (final (file, _) in files) file]);
    } catch (_) {
      // Best-effort outside real devices (e.g., web or widget tests).
    }
  }

  Future<void> _push(Widget page) async {
    await Navigator.of(context)
        .push(MaterialPageRoute<void>(builder: (_) => page));
    if (mounted) {
      await _loadUploads();
      setState(() {});
    }
  }

  void _showAppearanceSheet() {
    showAppSheet<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) {
        final theme = Theme.of(sheetCtx);
        final ink = theme.colorScheme.onSurface;
        final current = ThemeStore.mode.value;
        const options = [
          (ThemeMode.light, TablerIcons.sun, 'Light'),
          (ThemeMode.dark, TablerIcons.moon, 'Dark'),
          (ThemeMode.system, TablerIcons.deviceMobile, 'System'),
        ];
        return Material(
          type: MaterialType.transparency,
          child: SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 12, 20, 20),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.only(bottom: 10),
                    child: Text('Appearance', style: theme.textTheme.titleLarge),
                  ),
                  for (var i = 0; i < options.length; i++) ...[
                    if (i > 0)
                      Divider(
                        height: 1,
                        thickness: 0.7,
                        color: theme.colorScheme.outlineVariant,
                      ),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: () {
                        ThemeStore.setMode(options[i].$1);
                        Navigator.of(sheetCtx).pop();
                        if (mounted) setState(() {});
                      },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 2,
                        ),
                        child: Row(
                          children: [
                            Icon(options[i].$2, size: 21, color: ink),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                options[i].$3,
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: ink,
                                  fontWeight: current == options[i].$1
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                ),
                              ),
                            ),
                            if (current == options[i].$1)
                              Icon(
                                TablerIcons.check,
                                size: 20,
                                color: theme.colorScheme.primary,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  void _showAboutSheet() {
    var checking = false;
    var upToDate = false;
    showAppSheet<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => StatefulBuilder(
        builder: (context, setModal) {
          final theme = Theme.of(context);
          final ink = theme.colorScheme.onSurface;
          return Material(
            type: MaterialType.transparency,
            child: SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text('Sajilo', style: theme.textTheme.headlineSmall),
                        Text(
                          'Design',
                          style: theme.textTheme.headlineSmall?.copyWith(
                            color: theme.colorScheme.primary,
                          ),
                        ),
                        const SizedBox(width: 4),
                        Container(
                          width: 5,
                          height: 5,
                          margin: const EdgeInsets.only(top: 7),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.primary,
                            shape: BoxShape.circle,
                          ),
                        ),
                        const Spacer(),
                        if (_versionLabel.isNotEmpty)
                          Container(
                            padding: const EdgeInsets.symmetric(
                              horizontal: 10,
                              vertical: 4,
                            ),
                            decoration: BoxDecoration(
                              color: theme.colorScheme.surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(999),
                            ),
                            child: Text(
                              _versionLabel,
                              style: theme.textTheme.labelSmall?.copyWith(
                                color: ink,
                                fontWeight: FontWeight.w600,
                              ),
                            ),
                          ),
                      ],
                    ),
                    const SizedBox(height: 14),
                    Text(
                      'Open-source, offline-first design app built with Flutter. Your work stays on this phone.',
                      style: theme.textTheme.bodyMedium?.copyWith(
                        color: ink,
                        height: 1.5,
                      ),
                    ),
                    const SizedBox(height: 6),
                    Text(
                      'GPL-3.0 · github.com/st4nz/SajiloDesign',
                      style: theme.textTheme.bodySmall,
                    ),
                    const SizedBox(height: 20),
                    Divider(
                      height: 1,
                      color: theme.colorScheme.outlineVariant,
                    ),
                    const SizedBox(height: 4),
                    InkWell(
                      borderRadius: BorderRadius.circular(12),
                      onTap: checking
                          ? null
                          : () async {
                              setModal(() {
                                checking = true;
                                upToDate = false;
                              });
                              final found = await UpdatePrompt.checkAndShow(
                                this.context,
                                manual: true,
                              );
                              if (context.mounted) {
                                setModal(() {
                                  checking = false;
                                  upToDate = !found;
                                });
                              }
                            },
                      child: Padding(
                        padding: const EdgeInsets.symmetric(
                          vertical: 14,
                          horizontal: 2,
                        ),
                        child: Row(
                          children: [
                            if (checking)
                              SizedBox(
                                width: 19,
                                height: 19,
                                child: CircularProgressIndicator(
                                  strokeWidth: 2,
                                  color: ink,
                                ),
                              )
                            else if (upToDate)
                              Icon(TablerIcons.check, size: 20, color: ink)
                            else
                              Icon(
                                TablerIcons.cloudDownload,
                                size: 20,
                                color: ink,
                              ),
                            const SizedBox(width: 14),
                            Expanded(
                              child: Text(
                                checking
                                    ? 'Checking for updates…'
                                    : upToDate
                                    ? 'Up to date'
                                    : 'Check for updates',
                                style: theme.textTheme.bodyLarge?.copyWith(
                                  color: ink,
                                  fontWeight: FontWeight.w500,
                                ),
                              ),
                            ),
                            if (!checking && !upToDate)
                              Icon(
                                TablerIcons.chevronRight,
                                size: 14,
                                color: theme.colorScheme.onSurfaceVariant,
                              ),
                          ],
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final trashCount = widget.trash.length;
    final customFontsCount = FontStore.fonts.length;
    final uploadsCount = _uploads.length;

    return SafeArea(
      bottom: false,
      child: CustomScrollView(
        controller: _scrollCtrl,
        physics: const BouncingScrollPhysics(
          parent: AlwaysScrollableScrollPhysics(),
        ),
        slivers: [
          SliverPersistentHeader(
            pinned: true,
            delegate: _MoreHeaderDelegate(
              theme: theme,
              scrollController: _scrollCtrl,
            ),
          ),
          SliverPadding(
            padding: const EdgeInsets.fromLTRB(20, 12, 20, 112),
            sliver: SliverList(
              delegate: SliverChildListDelegate([
                const _SectionLabel('Assets'),
                _MenuRow(
                  icon: TablerIcons.palette,
                  label: 'Brand kit',
                  trailingText: BrandKitStore.kits.length > 1
                      ? '${BrandKitStore.kits.length} kits'
                      : (BrandKitStore.current.colors.isNotEmpty
                            ? '${BrandKitStore.current.colors.length}'
                            : null),
                  onTap: () => _push(const BrandKitPage()),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.letterCase,
                  label: 'My fonts',
                  trailingText: customFontsCount > 0
                      ? '$customFontsCount'
                      : null,
                  onTap: () => _push(const _FontsPage()),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.cloudUpload,
                  label: 'My uploads',
                  trailingText: uploadsCount > 0 ? '$uploadsCount' : null,
                  onTap: () => _push(const _UploadsPage()),
                ),
                const SizedBox(height: 30),

                const _SectionLabel('Designs'),
                _MenuRow(
                  icon: TablerIcons.trash,
                  label: 'Trash',
                  trailingText: trashCount > 0 ? '$trashCount' : null,
                  onTap: () => _push(
                    _TrashPage(
                      initialItems: widget.trash,
                      onRestore: widget.onRestoreDraft,
                      onDeleteForever: widget.onDeleteForever,
                      onEmptyTrash: widget.onEmptyTrash,
                    ),
                  ),
                ),
                const SizedBox(height: 30),

                const _SectionLabel('Preferences'),
                ValueListenableBuilder<ThemeMode>(
                  valueListenable: ThemeStore.mode,
                  builder: (context, mode, _) => _MenuRow(
                    icon: mode == ThemeMode.dark
                        ? TablerIcons.moon
                        : TablerIcons.sun,
                    label: 'Appearance',
                    trailingText: ThemeStore.labelFor(mode),
                    onTap: _showAppearanceSheet,
                  ),
                ),
                const SizedBox(height: 30),

                const _SectionLabel('Support & info'),
                _MenuRow(
                  icon: TablerIcons.helpCircle,
                  label: 'Help & feedback',
                  onTap: () => _push(
                    const _InfoPage(
                      title: 'Help & feedback',
                      sections: [
                        (
                          'Getting started',
                          '• Start from a template or quick size on Home (Instagram Post, Story, Poster, Presentation, YouTube Thumbnail, or Custom).\n• Tap the center + button on the bottom bar to pick a photo or video straight from your Camera roll.\n• Use Templates to browse by category (News, Sports, Marriage Invitation, Birthdays, Resume, Festivals) or search in English and Nepali.\n• All saved designs live in Library, along with Saved templates and imported My templates.',
                        ),
                        (
                          'Editing shortcuts',
                          '• Tap the empty canvas to change background color/photo, add or duplicate a page, or select everything.\n• Double-tap any text layer to edit inline, or double-tap/use the bottom bar for Font, Size, Style, Effects, and curved text.\n• Long-press to multi-select elements, group them, or align and tidy up spacing.\n• Swipe horizontally past the last page to add a new blank page; tap the page count pill (e.g., 1/2) or pinch down to open the Pages overview.',
                        ),
                        (
                          'Photos, fonts & Brand kit',
                          '• Select an image to access Replace, Adjust, Remove BG (offline U²-Net-P), Pixel eraser, Filters, Crop, Flip, Style, Corners, Shadow, and Colors.\n• Background removal runs offline on your phone — no upload needed. If a device lacks Google Play services for LiteRT, the editor will let you know.\n• Import your own .ttf fonts under More → My fonts and manage reusable palettes, typography, logos, and graphics under More → Brand kit.',
                        ),
                        (
                          'Saving, version history & exporting',
                          '• Drafts auto-save locally on your phone as you work — no account or internet required.\n• Open the editor ••• menu for Version history, Find and replace text, Resize, Mode (Editing / Viewing preview), and Rulers & guides.\n• Tap the quick Download icon for a fast PNG, or Export to share directly to installed apps or save as PNG (with optional transparency), JPG, SVG, or multi-page PDF (with Digital/Print presets, optional crop marks & bleed, and compression).',
                        ),
                        (
                          'Recovering deleted work',
                          'Deleted drafts move to More → Trash instead of disappearing right away. Open any card menu inside Trash to restore it back to Library or delete it permanently.',
                        ),
                        (
                          'Troubleshooting',
                          '• Photos or videos not showing in Camera roll: make sure media access is allowed in Android Settings → Apps → SajiloDesign → Permissions.\n• Export or share fails: verify you have free storage space and try lowering export Size (e.g., 1×).\n• Elements photo search returns no results: online search uses Wikipedia, Wikimedia Commons, and Openverse, so check your internet connection and retry.',
                        ),
                        (
                          'Updates & offline use',
                          'SajiloDesign works offline for designing and exporting. To check manually for a new release, open More → About → Check for updates.',
                        ),
                        (
                          'Contact the developer',
                          'Need help, spotted a bug, or have a feature idea? Reach out directly:\n\n• Email: st4nzz@proton.me\n• GitHub Issues: github.com/st4nz/SajiloDesign/issues\n\nWhen reporting a bug, it helps to include your app version (from More → About), Android version / phone model, and short steps to reproduce the issue (or a screenshot).',
                        ),
                      ],
                    ),
                  ),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.shieldCheck,
                  label: 'Privacy policy',
                  onTap: () => _push(
                    const _InfoPage(
                      title: 'Privacy policy',
                      sections: [
                        (
                          'Last updated & scope',
                          'Last updated: January 1, 2027.\n\nThis Privacy Policy explains how SajiloDesign (package com.sajilodesign.app), an open-source, offline-first design application released under GPL-3.0-only, handles your data and device permissions. SajiloDesign is maintained without a backend server, cloud platform, or advertising network.',
                        ),
                        (
                          'Summary — zero tracking, local-first',
                          'SajiloDesign does not collect, sell, rent, or transmit your personal data to the developer.\n\n• No accounts, sign-ups, or logins.\n• No analytics, telemetry, or usage tracking SDKs.\n• No advertising SDKs or personalized ads.\n• No crash-reporting services.\n• No cloud sync or remote storage of your designs.',
                        ),
                        (
                          'Data stored locally on your device',
                          'Everything you create or customize stays inside your device’s private app storage:\n\n• Designs & multi-page drafts (including layout, text, colors, and version history snapshots).\n• Brand Kits (brand names, color palettes, typography settings, logos, and voice notes).\n• Imported fonts (.ttf files stored locally in your fonts folder).\n• Photos, videos, mockups, and downloaded Elements media copied into your local uploads folder so drafts work offline.\n• Soft-deleted drafts kept in Trash until you restore or permanently delete them.\n• App preferences such as Light/Dark/System theme mode, recent searches, template favorites, and export/download settings.\n\nNone of this data is automatically sent off your device.',
                        ),
                        (
                          'Optional network access',
                          'SajiloDesign only connects to the internet for two user-facing features:\n\n1. In-app updater (GitHub Releases)\nThe app checks https://api.github.com/repos/st4nz/SajiloDesign/releases (network fetches throttled to once per hour; tapping "Later" snoozes prompts for 5 hours) to see if a newer APK exists. When you choose to update, the ABI-matched APK is downloaded from GitHub Releases directly to your device cache and handed to Android’s package installer.\n\n2. Elements photo search (Wikimedia & Openverse)\nOnly when you actively search for photos inside Elements, the app sends your search text to Wikipedia (en.wikipedia.org or ne.wikipedia.org for Devanagari queries), Wikimedia Commons (commons.wikimedia.org), and Openverse (api.openverse.org). When you select a photo, it is downloaded to local storage so your draft stays offline-readable.\n\nWhen these requests occur, those external providers receive standard HTTP metadata (such as your IP address, User-Agent header, and requested URL or search query) under their own privacy policies.',
                        ),
                        (
                          'On-device processing & background removal',
                          'Image editing, filters, color extraction, chart rendering, SVG/PDF export, and background removal all run locally on your phone.\n\nBackground removal uses a bundled U²-Net-P machine learning model executed offline via Google AI Edge’s LiteRT runtime (through Google Play services when available). Your images and cutout masks are not uploaded to any remote server for processing.',
                        ),
                        (
                          'Android permissions & why we request them',
                          '• INTERNET — Used solely for GitHub Releases update checks/downloads and Elements photo searches.\n• READ_MEDIA_IMAGES, READ_MEDIA_VIDEO, READ_MEDIA_VISUAL_USER_SELECTED, and READ_EXTERNAL_STORAGE (Android 12 and older) — Used solely to display photos and videos inside the in-app Camera roll picker when you choose media for a design.\n• WRITE_EXTERNAL_STORAGE (Android 9 and older) — Used solely to save exported designs to your device gallery.\n• REQUEST_INSTALL_PACKAGES — Used solely to let Android’s system installer open an update APK that you chose to download.\n• FOREGROUND_SERVICE, FOREGROUND_SERVICE_MEDIA_PROCESSING, and POST_NOTIFICATIONS — Used solely to finish MP4 video exports reliably in the background and display export progress notifications.\n\nSajiloDesign does not request location, contacts, microphone, camera capture beyond the system picker, SMS, call logs, or background tracking permissions.',
                        ),
                        (
                          'Sharing, installed apps & incoming media',
                          'When you tap Export / Share, Android lets SajiloDesign check whether supported social and messaging apps declared in the app manifest (such as WhatsApp, Instagram, Facebook, Telegram, Viber, Gmail, and others) are installed strictly so it can show relevant direct-share shortcuts on your phone. That list is never stored, logged, or transmitted.\n\nWhen you share a design, PDF, image, video, or template (.json) file to another app, SajiloDesign hands the file directly to that app or the Android system share sheet. From that point onward, the receiving app’s privacy policy applies.\n\nWhen you share an image or video into SajiloDesign from another app, the file is copied into local app storage so you can edit it offline.',
                        ),
                        (
                          'Data retention & your control',
                          'You remain in full control of all local data:\n\n• Drafts & Trash — Delete any draft to Trash, restore it, or permanently delete it under More → Trash.\n• Custom fonts — Remove imported fonts under More → My fonts.\n• Saved media — Delete uploaded or downloaded media under More → My uploads.\n• Brand Kits — Edit or delete kits, palettes, and logos under More → Brand kit.\n• Complete removal — Clearing SajiloDesign’s app storage in Android Settings or uninstalling the app permanently removes all local drafts, fonts, uploads, Trash, and preferences.\n\nFiles you explicitly exported to your phone’s Gallery or shared elsewhere remain in those locations until you delete them there.',
                        ),
                        (
                          'Third-party services & open-source notices',
                          'SajiloDesign includes no third-party analytics or ad libraries. External services involved only when triggered are:\n\n• GitHub Releases (github.com) — app update checks and APK hosting.\n• Wikimedia Foundation (wikipedia.org / commons.wikimedia.org) — public photo search inside Elements.\n• Openverse (api.openverse.org) — openly licensed photo search inside Elements.\n• Google Play services (LiteRT runtime) — local on-device execution of the bundled background-removal model on supported Android devices.\n\nOpen-source software and asset licenses are documented in THIRD_PARTY_NOTICES.md in the repository.',
                        ),
                        (
                          'Children’s privacy',
                          'Because SajiloDesign requires no account and collects no personal information on developer servers, it does not knowingly collect personal data from children under 13 (or any other user). Parents and guardians should note that Elements photo search queries third-party public catalogs when a user searches online.',
                        ),
                        (
                          'Changes to this policy',
                          'We may update this Privacy Policy when new features, permissions, or third-party integrations are added. Any updates will be included directly inside the app and in the project repository with an updated "Last updated" date above.',
                        ),
                        (
                          'Contact & source code verification',
                          'Because SajiloDesign is open-source under GPL-3.0-only, anyone can inspect its code, permissions, and network calls directly at:\n\ngithub.com/st4nz/SajiloDesign\n\nFor privacy questions, bug reports, or security disclosures, open an issue at:\n\ngithub.com/st4nz/SajiloDesign/issues',
                        ),
                      ],
                    ),
                  ),
                ),
                const _RowDivider(),
                _MenuRow(
                  icon: TablerIcons.infoCircle,
                  label: 'About',
                  trailingText: _versionLabel.isEmpty ? null : _versionLabel,
                  onTap: _showAboutSheet,
                ),
              ]),
            ),
          ),
        ],
      ),
    );
  }
}

