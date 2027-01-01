import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../data/catalog.dart';
import '../../models/editor_element.dart';
import '../../services/brand_kit_store.dart';
import '../../services/font_store.dart';
import '../more/brand_kit_page.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/editor_slider.dart';
import '../../widgets/element_style_helpers.dart';
import '../../widgets/glass_surface.dart';

/// Resolves a readable display label for an element's current [fontFamily].
String fontLabelFor(String? fontFamily) {
  if (fontFamily == null || fontFamily.isEmpty) return 'System';
  for (final f in editorFonts) {
    if (f.family == fontFamily) return f.label;
  }
  for (final f in FontStore.fonts) {
    if (f.family == fontFamily) return f.label;
  }
  return fontFamily;
}

/// Circular minus/plus stepper used beside text sliders.
class _TextStepButton extends StatelessWidget {
  const _TextStepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled
                ? scheme.onSurface.withValues(alpha: 0.24)
                : scheme.outlineVariant,
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 38,
            height: 38,
            child: Icon(
              icon,
              size: 18,
              color: enabled
                  ? scheme.onSurface
                  : scheme.onSurfaceVariant.withValues(alpha: 0.4),
            ),
          ),
        ),
      ),
    );
  }
}

/// Item 3: Document text styles sheet with Title (36), Subtitle (39),
/// Heading (24.8), Subheading (18), Section header (13.5), and Body (20).
class DocumentTextStylePreset {
  const DocumentTextStylePreset({
    required this.label,
    required this.fontSize,
    required this.sizeLabel,
    required this.bold,
    required this.previewSize,
  });

  final String label;
  final double fontSize;
  final String sizeLabel;
  final bool bold;
  final double previewSize;
}

const documentTextStylePresets = <DocumentTextStylePreset>[
  DocumentTextStylePreset(
    label: 'Title',
    fontSize: 36,
    sizeLabel: '36',
    bold: true,
    previewSize: 22,
  ),
  DocumentTextStylePreset(
    label: 'Subtitle',
    fontSize: 39,
    sizeLabel: '39',
    bold: false,
    previewSize: 19,
  ),
  DocumentTextStylePreset(
    label: 'Heading',
    fontSize: 24.8,
    sizeLabel: '24.8',
    bold: true,
    previewSize: 18,
  ),
  DocumentTextStylePreset(
    label: 'Subheading',
    fontSize: 18,
    sizeLabel: '18',
    bold: true,
    previewSize: 15.5,
  ),
  DocumentTextStylePreset(
    label: 'Section header',
    fontSize: 13.5,
    sizeLabel: '13.5',
    bold: true,
    previewSize: 13.5,
  ),
  DocumentTextStylePreset(
    label: 'Body',
    fontSize: 20,
    sizeLabel: '20',
    bold: false,
    previewSize: 14,
  ),
];

Future<void> showDocumentTextStylesSheet(
  BuildContext context, {
  required EditorElement element,
  required ValueChanged<VoidCallback> onToggle,
}) {
  return showCanvasGlassPopup<void>(
    context: context,
    scrollable: true,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Builder(
          builder: (context) {
            final theme = Theme.of(context);
            final scheme = theme.colorScheme;
            final ink = scheme.onSurface;
            final muted = scheme.onSurfaceVariant;
            void openBrandKit() {
              Navigator.of(sheetContext).pop();
              Navigator.of(context).push(
                MaterialPageRoute<void>(builder: (_) => const BrandKitPage()),
              );
            }

            return Padding(
              padding: const EdgeInsets.fromLTRB(0, 0, 0, 12),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  // Centered header with right-aligned checkmark close button.
                  Padding(
                    padding: const EdgeInsets.symmetric(horizontal: 8),
                    child: SizedBox(
                      height: 36,
                      child: Stack(
                        alignment: Alignment.center,
                        children: [
                          Text(
                            'Text styles',
                            style: theme.textTheme.titleMedium?.copyWith(
                              fontSize: 16.5,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                          ),
                          Positioned(
                            right: 0,
                            child: IconButton(
                              tooltip: 'Done',
                              padding: EdgeInsets.zero,
                              constraints: const BoxConstraints(
                                minWidth: 36,
                                minHeight: 36,
                              ),
                              onPressed: () => Navigator.of(sheetContext).pop(),
                              icon: Icon(
                                TablerIcons.check,
                                size: 22,
                                color: ink,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),

                  // Brand Kit typography row (live from local BrandKitStore).
                  ValueListenableBuilder<BrandKit>(
                    valueListenable: BrandKitStore.notifier,
                    builder: (context, kit, _) {
                      final configured = BrandTextRole.values
                          .where(
                            (role) =>
                                (kit.styleFor(role).family ?? '').isNotEmpty,
                          )
                          .toList();
                      return Column(
                        crossAxisAlignment: CrossAxisAlignment.stretch,
                        children: [
                          Padding(
                            padding: const EdgeInsets.fromLTRB(20, 2, 14, 2),
                            child: Row(
                              children: [
                                Container(
                                  width: 30,
                                  height: 30,
                                  decoration: BoxDecoration(
                                    color: scheme.surfaceContainerHighest,
                                    shape: BoxShape.circle,
                                    border: Border.all(
                                      color: scheme.outlineVariant,
                                      width: 0.8,
                                    ),
                                  ),
                                  child: Icon(
                                    TablerIcons.palette,
                                    size: 16,
                                    color: ink,
                                  ),
                                ),
                                const SizedBox(width: 10),
                                Expanded(
                                  child: Text(
                                    kit.name.trim().isEmpty
                                        ? 'Brand Kit'
                                        : kit.name,
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                    style: theme.textTheme.titleSmall?.copyWith(
                                      fontSize: 14.5,
                                      fontWeight: FontWeight.w700,
                                      color: ink,
                                    ),
                                  ),
                                ),
                                TextButton(
                                  onPressed: openBrandKit,
                                  style: TextButton.styleFrom(
                                    foregroundColor: ink,
                                    minimumSize: Size.zero,
                                    padding: const EdgeInsets.symmetric(
                                      horizontal: 10,
                                      vertical: 6,
                                    ),
                                    tapTargetSize:
                                        MaterialTapTargetSize.shrinkWrap,
                                  ),
                                  child: const Text(
                                    'Edit',
                                    style: TextStyle(
                                      fontFamily: 'InterUI',
                                      fontSize: 13.5,
                                      fontWeight: FontWeight.w700,
                                    ),
                                  ),
                                ),
                              ],
                            ),
                          ),
                          if (configured.isEmpty)
                            InkWell(
                              onTap: openBrandKit,
                              child: Padding(
                                padding: const EdgeInsets.fromLTRB(
                                  24,
                                  6,
                                  20,
                                  10,
                                ),
                                child: Row(
                                  children: [
                                    Icon(
                                      TablerIcons.plus,
                                      size: 20,
                                      color: ink,
                                    ),
                                    const SizedBox(width: 12),
                                    Expanded(
                                      child: Text(
                                        'Add your brand fonts in Brand Kit',
                                        style: TextStyle(
                                          fontFamily: 'InterUI',
                                          fontSize: 14,
                                          fontWeight: FontWeight.w400,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                  ],
                                ),
                              ),
                            )
                          else
                            for (final role in configured)
                              InkWell(
                                onTap: () {
                                  final spec = kit.styleFor(role);
                                  onToggle(() {
                                    element.fontFamily = spec.family;
                                    element.fontSize = spec.fontSize;
                                    element.bold = spec.fontWeight >= 600;
                                  });
                                  Navigator.of(sheetContext).pop();
                                },
                                child: Padding(
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 24,
                                    vertical: 11,
                                  ),
                                  child: Row(
                                    children: [
                                      Expanded(
                                        child: Text(
                                          role.label,
                                          maxLines: 1,
                                          overflow: TextOverflow.ellipsis,
                                          style: TextStyle(
                                            fontFamily: specFamily(
                                              kit.styleFor(role).family,
                                            ),
                                            fontSize: role == BrandTextRole.title
                                                ? 22
                                                : role == BrandTextRole.subtitle
                                                ? 19
                                                : role == BrandTextRole.heading
                                                ? 17.5
                                                : 15,
                                            fontWeight: kit
                                                .styleFor(role)
                                                .weight,
                                            color: ink,
                                          ),
                                        ),
                                      ),
                                      Icon(
                                        TablerIcons.chevronRight,
                                        size: 17,
                                        color: muted,
                                      ),
                                    ],
                                  ),
                                ),
                              ),
                        ],
                      );
                    },
                  ),

                  Divider(
                    height: 1,
                    thickness: 0.7,
                    color: scheme.outlineVariant,
                  ),

                  // Document styles header + open borderless hierarchy list.
                  Padding(
                    padding: const EdgeInsets.fromLTRB(20, 10, 20, 4),
                    child: Row(
                      children: [
                        Icon(TablerIcons.fileText, size: 18, color: ink),
                        const SizedBox(width: 10),
                        Text(
                          'Document styles',
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontSize: 13.5,
                            fontWeight: FontWeight.w700,
                            color: ink,
                          ),
                        ),
                      ],
                    ),
                  ),
                  for (final preset in documentTextStylePresets) ...[
                    Builder(
                      builder: (context) {
                        final isActive =
                            (element.fontSize - preset.fontSize).abs() < 0.05 &&
                            element.bold == preset.bold;
                        final (displaySize, displayWeight) =
                            switch (preset.label) {
                              'Title' => (26.0, FontWeight.w400),
                              'Subtitle' => (20.0, FontWeight.w700),
                              'Heading' => (18.0, FontWeight.w700),
                              'Subheading' => (15.5, FontWeight.w700),
                              'Section header' => (13.5, FontWeight.w700),
                              _ => (14.0, FontWeight.w400),
                            };
                        return Padding(
                          padding: const EdgeInsets.symmetric(horizontal: 8),
                          child: Material(
                            color: isActive
                                ? scheme.surfaceContainerHighest
                                : Colors.transparent,
                            borderRadius: BorderRadius.circular(14),
                            child: InkWell(
                              borderRadius: BorderRadius.circular(14),
                              onTap: () {
                                onToggle(() {
                                  element.fontSize = preset.fontSize;
                                  element.bold = preset.bold;
                                });
                                Navigator.of(sheetContext).pop();
                              },
                              child: Padding(
                                padding: const EdgeInsets.symmetric(
                                  horizontal: 18,
                                  vertical: 7,
                                ),
                                child: Row(
                                  children: [
                                    Expanded(
                                      child: Text(
                                        preset.label,
                                        style: TextStyle(
                                          fontFamily: 'InterUI',
                                          fontSize: displaySize,
                                          fontWeight: displayWeight,
                                          color: ink,
                                        ),
                                      ),
                                    ),
                                    Icon(
                                      TablerIcons.chevronRight,
                                      size: 17,
                                      color: muted,
                                    ),
                                  ],
                                ),
                              ),
                            ),
                          ),
                        );
                      },
                    ),
                  ],
                ],
              ),
            );
          },
        ),
      ),
    ),
  );
}

String? specFamily(String? family) =>
    (family == null || family.isEmpty) ? null : family;

/// Item 6: Format sheet with 3 rows:
/// 1) Bold, Italic, Underline, Strikethrough, Uppercase
/// 2) Left, Center, Right, Justify alignment
/// 3) None, Bullet list, Numbered list
Future<void> showTextFormatSheet(
  BuildContext context, {
  required EditorElement element,
  required ValueChanged<VoidCallback> onToggle,
}) {
  return showAppSheet<void>(
    context: context,
    barrierColor: Colors.transparent,
    dismissible: true,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        child: StatefulBuilder(
          builder: (context, setSheet) {
            void toggle(void Function() fn) {
              onToggle(fn);
              setSheet(() {});
            }

            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 14),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Center(
                      child: Text(
                        'Format',
                        style: Theme.of(context).textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: 12),
                  // Line 1: Bold, Italic, Underline, Strikethrough, Case
                  Row(
                    children: [
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Bold',
                          selected: element.bold,
                          child: const Text(
                            'B',
                            style: TextStyle(
                              fontWeight: FontWeight.w800,
                              fontSize: 17,
                            ),
                          ),
                          onTap: () => toggle(() => element.bold = !element.bold),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Italic',
                          selected: element.italic,
                          child: const Text(
                            'I',
                            style: TextStyle(
                              fontStyle: FontStyle.italic,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                          onTap: () =>
                              toggle(() => element.italic = !element.italic),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Underline',
                          selected: element.textUnderline,
                          child: const Text(
                            'U',
                            style: TextStyle(
                              decoration: TextDecoration.underline,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                          onTap: () => toggle(
                            () => element.textUnderline = !element.textUnderline,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Strikethrough',
                          selected: element.textStrikethrough,
                          child: const Text(
                            'S',
                            style: TextStyle(
                              decoration: TextDecoration.lineThrough,
                              fontWeight: FontWeight.w600,
                              fontSize: 17,
                            ),
                          ),
                          onTap: () => toggle(
                            () => element.textStrikethrough =
                                !element.textStrikethrough,
                          ),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Uppercase',
                          selected: element.uppercase,
                          child: const Text(
                            'AA',
                            style: TextStyle(
                              fontWeight: FontWeight.w700,
                              fontSize: 13.5,
                            ),
                          ),
                          onTap: () =>
                              toggle(() => element.uppercase = !element.uppercase),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Line 2: Alignment
                  Row(
                    children: [
                      for (final item in const [
                        ('left', 'Align left', TablerIcons.alignLeft),
                        ('center', 'Align center', TablerIcons.alignCenter),
                        ('right', 'Align right', TablerIcons.alignRight),
                        ('justify', 'Justify', TablerIcons.alignJustified),
                      ]) ...[
                        if (item.$1 != 'left') const SizedBox(width: 8),
                        Expanded(
                          child: _FormatButton(
                            tooltip: item.$2,
                            selected: element.textAlign == item.$1,
                            child: Icon(item.$3, size: 19),
                            onTap: () =>
                                toggle(() => element.textAlign = item.$1),
                          ),
                        ),
                      ],
                    ],
                  ),
                  const SizedBox(height: 10),
                  // Line 3: List styles
                  Row(
                    children: [
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'No list',
                          selected: element.textListMode == 'none',
                          child: const Text(
                            'None',
                            style: TextStyle(
                              fontSize: 13,
                              fontWeight: FontWeight.w600,
                            ),
                          ),
                          onTap: () =>
                              toggle(() => element.textListMode = 'none'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Bullet list',
                          selected: element.textListMode == 'bullet',
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(TablerIcons.list, size: 17),
                              SizedBox(width: 4),
                              Text(
                                'Bullet',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          onTap: () =>
                              toggle(() => element.textListMode = 'bullet'),
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: _FormatButton(
                          tooltip: 'Numbered list',
                          selected: element.textListMode == 'numbered',
                          child: const Row(
                            mainAxisSize: MainAxisSize.min,
                            children: [
                              Icon(TablerIcons.listNumbers, size: 17),
                              SizedBox(width: 4),
                              Text(
                                '1. List',
                                style: TextStyle(
                                  fontSize: 13,
                                  fontWeight: FontWeight.w600,
                                ),
                              ),
                            ],
                          ),
                          onTap: () =>
                              toggle(() => element.textListMode = 'numbered'),
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
          );
          },
        ),
      ),
    ),
  );
}

class _FormatButton extends StatelessWidget {
  const _FormatButton({
    required this.tooltip,
    required this.selected,
    required this.child,
    required this.onTap,
  });

  final String tooltip;
  final bool selected;
  final Widget child;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final fg = scheme.onSurface;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: selected
            ? (isDark ? const Color(0xFF2A2D38) : Colors.white)
            : (isDark ? const Color(0xFF23252C) : const Color(0xFFF3F4F6)),
        borderRadius: BorderRadius.circular(12),
        child: InkWell(
          onTap: onTap,
          borderRadius: BorderRadius.circular(12),
          child: AnimatedContainer(
            duration: const Duration(milliseconds: 150),
            curve: Curves.easeOutCubic,
            height: 44,
            alignment: Alignment.center,
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(12),
              border: Border.all(
                color: selected ? fg : scheme.outlineVariant,
                width: selected ? 1.5 : 1,
              ),
            ),
            child: IconTheme(
              data: IconThemeData(color: fg, size: 19),
              child: DefaultTextStyle.merge(
                style: TextStyle(color: fg),
                child: child,
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Item 7: Scrollable non-full-screen Advanced popup:
/// a) Letter spacing (-200..800, default 0) with -/+ buttons beside slider
/// b) Line spacing (0.5..2.5, default 1.4) with -/+ buttons beside slider
/// c) Anchor text box (Top / Middle / Bottom)
/// d) Formatting -> Text position (A₂ subscript, A normal, A² superscript)
Future<void> showTextAdvancedSheet(
  BuildContext context, {
  required EditorElement element,
  required void Function(void Function()) mutate,
  required void Function(EditorElement) liveUpdate,
  required VoidCallback startGesture,
  required VoidCallback endGesture,
}) {
  // Canva-style letter spacing stores em-thousandths in UI while keeping
  // EditorElement.letterSpacing in px so existing templates stay compatible.
  double trackingOf(EditorElement e) {
    final fs = math.max(1.0, e.fontSize);
    return ((e.letterSpacing / fs) * 1000.0).clamp(-200.0, 800.0);
  }

  void setTracking(EditorElement e, double tracking) {
    final fs = math.max(1.0, e.fontSize);
    e.letterSpacing = (tracking.clamp(-200.0, 800.0) / 1000.0) * fs;
  }

  return showCanvasGlassPopup<void>(
    context: context,
    scrollable: true,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: StatefulBuilder(
        builder: (context, setSheet) {
          final tracking = trackingOf(element);
          final lineHeight = element.lineHeight.clamp(0.5, 2.5);

          void stepTracking(double delta) {
            mutate(
              () => setTracking(element, (tracking + delta).roundToDouble()),
            );
            setSheet(() {});
          }

          void stepLineHeight(double delta) {
            mutate(() {
              element.lineHeight = (lineHeight + delta)
                  .clamp(0.5, 2.5)
                  .toDouble();
            });
            setSheet(() {});
          }

          return SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(20, 4, 20, 22),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Center(
                    child: Text(
                      'Advanced',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                  const SizedBox(height: 12),
                    EditorSlider(
                      label: 'Letter spacing',
                      valueText: tracking.round().toString(),
                      sliderKey: const ValueKey('letter-spacing-slider'),
                      value: tracking,
                      min: -200,
                      max: 800,
                      defaultValue: 0,
                      leading: _TextStepButton(
                        icon: TablerIcons.minus,
                        tooltip: 'Decrease letter spacing',
                        onTap: tracking <= -200 ? null : () => stepTracking(-10),
                      ),
                      trailing: _TextStepButton(
                        icon: TablerIcons.plus,
                        tooltip: 'Increase letter spacing',
                        onTap: tracking >= 800 ? null : () => stepTracking(10),
                      ),
                      onChangeStart: (_) => startGesture(),
                      onChanged: (v) {
                        setTracking(element, v.roundToDouble());
                        liveUpdate(element);
                        setSheet(() {});
                      },
                      onChangeEnd: (_) => endGesture(),
                    ),
                    const SizedBox(height: 14),
                    EditorSlider(
                      label: 'Line spacing',
                      valueText: lineHeight.toStringAsFixed(2),
                      sliderKey: const ValueKey('line-spacing-slider'),
                      value: lineHeight,
                      min: 0.5,
                      max: 2.5,
                      defaultValue: 1.4,
                      leading: _TextStepButton(
                        icon: TablerIcons.minus,
                        tooltip: 'Decrease line spacing',
                        onTap: lineHeight <= 0.5
                            ? null
                            : () => stepLineHeight(-0.05),
                      ),
                      trailing: _TextStepButton(
                        icon: TablerIcons.plus,
                        tooltip: 'Increase line spacing',
                        onTap: lineHeight >= 2.5
                            ? null
                            : () => stepLineHeight(0.05),
                      ),
                      onChangeStart: (_) => startGesture(),
                      onChanged: (v) {
                        element.lineHeight = v.clamp(0.5, 2.5).toDouble();
                        liveUpdate(element);
                        setSheet(() {});
                      },
                      onChangeEnd: (_) => endGesture(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Anchor text box',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final entry in const [
                          ('top', 'Top', TablerIcons.layoutAlignTop),
                          (
                            'middle',
                            'Middle',
                            TablerIcons.layoutAlignMiddle,
                          ),
                          (
                            'bottom',
                            'Bottom',
                            TablerIcons.layoutAlignBottom,
                          ),
                        ]) ...[
                          if (entry.$1 != 'top') const SizedBox(width: 8),
                          Expanded(
                            child: _FormatButton(
                              tooltip: entry.$2,
                              selected: element.textVerticalAlign == entry.$1,
                              child: Icon(entry.$3, size: 19),
                              onTap: () {
                                mutate(
                                  () => element.textVerticalAlign = entry.$1,
                                );
                                setSheet(() {});
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                    const SizedBox(height: 16),
                    Text(
                      'Formatting · Text position',
                      style: Theme.of(context).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Row(
                      children: [
                        for (final entry in const [
                          ('sub', 'Subscript', 'A₂'),
                          ('normal', 'Normal', 'A'),
                          ('super', 'Superscript', 'A²'),
                        ]) ...[
                          if (entry.$1 != 'sub') const SizedBox(width: 8),
                          Expanded(
                            child: _FormatButton(
                              tooltip: entry.$2,
                              selected: element.textScript == entry.$1,
                              child: Text(
                                entry.$3,
                                style: const TextStyle(
                                  fontSize: 16,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              onTap: () {
                                mutate(() => element.textScript = entry.$1);
                                setSheet(() {});
                              },
                            ),
                          ),
                        ],
                      ],
                    ),
                  ],
                ),
              ),
          );
        },
      ),
    ),
  );
}

void applyTextEffectPreset(EditorElement e, String id) {
  e.textEffect = id;
  switch (id) {
    case 'none':
      e.textShadow = false;
      e.textStrokeWidth = 0;
      e.textBgColor = null;
      e.textCurve = 0;
    case 'drop':
      e.textShadow = true;
      e.shadowOffsetX = 4;
      e.shadowOffsetY = 4;
      e.shadowBlur = 6;
      e.shadowColor = const Color(0x80000000);
      e.textStrokeWidth = 0;
      e.textBgColor = null;
    case 'glow':
      e.textShadow = true;
      e.shadowOffsetX = 0;
      e.shadowOffsetY = 0;
      e.shadowBlur = 18;
      e.shadowColor = e.color.withValues(alpha: 0.85);
      e.textStrokeWidth = 0;
      e.textBgColor = null;
    case 'echo':
      e.textShadow = true;
      e.shadowOffsetX = 5;
      e.shadowOffsetY = 5;
      e.shadowBlur = 0;
      e.shadowColor = e.color.withValues(alpha: 0.35);
      e.textStrokeWidth = 0;
      e.textBgColor = null;
    case 'outline':
      e.textShadow = false;
      e.textStrokeWidth = 2.5;
      e.textStrokeColor = e.color.computeLuminance() > 0.5
          ? const Color(0xFF111214)
          : Colors.white;
      e.textBgColor = null;
    case 'background':
      e.textShadow = false;
      e.textStrokeWidth = 0;
      e.textBgColor = e.color.computeLuminance() > 0.5
          ? const Color(0xFF111214)
          : const Color(0xFFFEF08A);
    case 'splice':
      e.textShadow = true;
      e.shadowOffsetX = 4;
      e.shadowOffsetY = 4;
      e.shadowBlur = 0;
      e.shadowColor = const Color(0x66000000);
      e.textStrokeWidth = 1.6;
      e.textStrokeColor = Colors.white;
      e.textBgColor = null;
    case 'hollow':
      e.textShadow = false;
      e.textStrokeWidth = 1.8;
      e.textStrokeColor = e.color;
      e.textBgColor = null;
    case 'neon':
      e.textShadow = true;
      e.shadowOffsetX = 0;
      e.shadowOffsetY = 0;
      e.shadowBlur = 20;
      e.shadowColor = e.color.withValues(alpha: 0.9);
      e.textStrokeWidth = 0;
      e.textBgColor = null;
    case 'curve':
      if (e.textCurve.abs() < 1.0) e.textCurve = 45;
    case 'glitch':
      e.textShadow = false;
      e.textStrokeWidth = 0;
      e.textBgColor = null;
  }
}

const _textEffectTabs = <({
  String label,
  List<List<(String id, String label)>> rows,
})>[
  (
    label: 'Style',
    rows: [
      [('none', 'None'), ('outline', 'Outline'), ('hollow', 'Hollow')],
      [('splice', 'Splice'), ('background', 'Background'), ('glitch', 'Glitch')],
    ],
  ),
  (
    label: 'Shadow',
    rows: [
      [('drop', 'Drop'), ('echo', 'Echo')],
      [('glow', 'Glow'), ('neon', 'Neon')],
    ],
  ),
  (
    label: 'Shape',
    rows: [
      [('none', 'None'), ('curve', 'Curve')],
    ],
  ),
];

int _initialEffectTabFor(String effectId) {
  for (var i = 0; i < _textEffectTabs.length; i++) {
    for (final row in _textEffectTabs[i].rows) {
      if (row.any((opt) => opt.$1 == effectId)) return i;
    }
  }
  return 0;
}

/// Item 8: Compact categorized text effects sheet matching Position's layout:
/// centered title, balanced white preset grids, and bottom category tabs
/// (Style, Shadow, Shape).
Future<void> showTextEffectsSheet(
  BuildContext context, {
  required EditorElement element,
  required ValueChanged<VoidCallback> onToggle,
  required void Function(EditorElement) liveUpdate,
  required VoidCallback startGesture,
  required VoidCallback endGesture,
}) {
  var activeTab = _initialEffectTabFor(element.textEffect);
  return showAppSheet<void>(
    context: context,
    barrierColor: Colors.transparent,
    dismissible: true,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: SingleChildScrollView(
        child: StatefulBuilder(
          builder: (context, setSheet) {
            final theme = Theme.of(context);
            final tab = _textEffectTabs[activeTab];
            final showCurveSlider =
                activeTab == 2 &&
                (element.textEffect == 'curve' || element.textCurve.abs() >= 1.0);
            return SafeArea(
              top: false,
              child: Padding(
                padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Center(
                      child: Text(
                        'Effects',
                        style: theme.textTheme.titleLarge,
                      ),
                    ),
                    const SizedBox(height: 12),
                    SmoothTabView(
                      child: Column(
                        key: ValueKey(activeTab),
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          for (var r = 0; r < tab.rows.length; r++) ...[
                            if (r > 0) const SizedBox(height: 10),
                            Row(
                              children: [
                                for (
                                  var c = 0;
                                  c < tab.rows[r].length;
                                  c++
                                ) ...[
                                  if (c > 0) const SizedBox(width: 10),
                                  Expanded(
                                    child: _EffectTile(
                                      id: tab.rows[r][c].$1,
                                      label: tab.rows[r][c].$2,
                                      selected:
                                          element.textEffect ==
                                          tab.rows[r][c].$1,
                                      onTap: () {
                                        onToggle(
                                          () => applyTextEffectPreset(
                                            element,
                                            tab.rows[r][c].$1,
                                          ),
                                        );
                                        setSheet(() {});
                                      },
                                    ),
                                  ),
                                ],
                              ],
                            ),
                          ],
                          SmoothTabView(
                            child: showCurveSlider
                                ? Padding(
                                    key: const ValueKey('curve-slider-on'),
                                    padding: const EdgeInsets.only(top: 14),
                                    child: EditorSlider(
                                      label: 'Curve',
                                      valueText: element.textCurve
                                          .round()
                                          .toString(),
                                      sliderKey: const ValueKey(
                                        'text-curve-slider',
                                      ),
                                      value: element.textCurve.clamp(
                                        -100.0,
                                        100.0,
                                      ),
                                      min: -100,
                                      max: 100,
                                      defaultValue: 0,
                                      onChangeStart: (_) => startGesture(),
                                      onChanged: (v) {
                                        element.textCurve = v;
                                        liveUpdate(element);
                                        setSheet(() {});
                                      },
                                      onChangeEnd: (_) => endGesture(),
                                    ),
                                  )
                                : const SizedBox(
                                    key: ValueKey('curve-slider-off'),
                                    width: double.infinity,
                                  ),
                          ),
                        ],
                      ),
                    ),
                    const SizedBox(height: 12),
                    Row(
                      children: [
                        for (final (i, entry) in _textEffectTabs.indexed)
                          Expanded(
                            child: Center(
                              child: GestureDetector(
                                key: ValueKey('fx-tab-$i'),
                                behavior: HitTestBehavior.opaque,
                                onTap: () => setSheet(() => activeTab = i),
                                child: AnimatedContainer(
                                  duration: const Duration(milliseconds: 180),
                                  curve: Curves.easeOutCubic,
                                  padding: const EdgeInsets.symmetric(
                                    horizontal: 14,
                                    vertical: 8,
                                  ),
                                  decoration: BoxDecoration(
                                    color: activeTab == i
                                        ? theme.colorScheme.primary.withValues(
                                            alpha: .12,
                                          )
                                        : Colors.transparent,
                                    borderRadius: BorderRadius.circular(20),
                                  ),
                                  child: FittedBox(
                                    fit: BoxFit.scaleDown,
                                    child: AnimatedDefaultTextStyle(
                                      duration: const Duration(
                                        milliseconds: 180,
                                      ),
                                      curve: Curves.easeOutCubic,
                                      style: (theme.textTheme.bodyMedium ??
                                              const TextStyle())
                                          .copyWith(
                                        fontWeight: activeTab == i
                                            ? FontWeight.w600
                                            : FontWeight.w500,
                                        color: activeTab == i
                                            ? theme.colorScheme.primary
                                            : theme
                                                .colorScheme
                                                .onSurfaceVariant,
                                      ),
                                      child: Text(entry.label),
                                    ),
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
            );
          },
        ),
      ),
    ),
  );
}

class _EffectTile extends StatelessWidget {
  const _EffectTile({
    required this.id,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String id;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final isDark = Theme.of(context).brightness == Brightness.dark;
    final ink = scheme.onSurface;
    final preview = EditorElement(
      id: '_fx_$id',
      type: ElementType.text,
      text: 'Ag',
      fontSize: 22,
      bold: true,
      color: id == 'neon' ? scheme.primary : ink,
    );
    if (id != 'curve') {
      applyTextEffectPreset(preview, id);
    }
    return Material(
      color: selected
          ? (isDark ? const Color(0xFF4C1D1D) : const Color(0xFFFEE2E2))
          : scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(12),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(12),
        child: AnimatedContainer(
          duration: const Duration(milliseconds: 150),
          curve: Curves.easeOutCubic,
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            border: Border.all(
              color: selected ? scheme.primary : scheme.outlineVariant,
              width: selected ? 1.5 : 1,
            ),
          ),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              SizedBox(
                height: 30,
                child: Center(
                  child: id == 'curve'
                      ? CustomPaint(
                          size: const Size(44, 28),
                          painter: CurvedTextPainter(
                            text: 'Ag',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.w700,
                              color: ink,
                            ),
                            curve: 55,
                          ),
                        )
                      : Text(
                          'Ag',
                          style: buildElementTextStyle(preview, 1.0),
                        ),
                ),
              ),
              const SizedBox(height: 4),
              Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  color: ink,
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
