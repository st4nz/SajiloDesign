import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../models/editor_element.dart';
import '../../widgets/canvas_popup.dart';
import '../../widgets/glass_surface.dart';

/// Position panel: centered title, three tabs — Arrange (layer order), Align
/// (canvas alignment), and Advanced (width/height/ratio/x/y/rotate fields).
class PositionSheet extends StatefulWidget {
  const PositionSheet({
    super.key,
    required this.element,
    required this.designWidth,
    required this.designHeight,
    required this.mutate,
    required this.onForward,
    required this.onBackward,
    required this.onToFront,
    required this.onToBack,
  });

  final EditorElement element;
  final double designWidth;
  final double designHeight;
  final void Function(void Function()) mutate;
  final VoidCallback onForward;
  final VoidCallback onBackward;
  final VoidCallback onToFront;
  final VoidCallback onToBack;

  static Future<void> show(
    BuildContext context, {
    required EditorElement element,
    required double designWidth,
    required double designHeight,
    required void Function(void Function()) mutate,
    required VoidCallback onForward,
    required VoidCallback onBackward,
    required VoidCallback onToFront,
    required VoidCallback onToBack,
  }) {
    return showAppSheet<void>(
      context: context,
      barrierColor: Colors.transparent,
      dismissible: true,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetContext) => Padding(
        padding: EdgeInsets.only(
          bottom: MediaQuery.viewInsetsOf(sheetContext).bottom,
        ),
        child: SingleChildScrollView(
          child: PositionSheet(
            element: element,
            designWidth: designWidth,
            designHeight: designHeight,
            mutate: mutate,
            onForward: onForward,
            onBackward: onBackward,
            onToFront: onToFront,
            onToBack: onToBack,
          ),
        ),
      ),
    );
  }

  @override
  State<PositionSheet> createState() => _PositionSheetState();
}

class _PositionSheetState extends State<PositionSheet> {
  int _tab = 0; // 0 = Arrange, 1 = Align, 2 = Advanced

  late final EditorElement el = widget.element;
  late final TextEditingController xCtrl = TextEditingController(
    text: el.x.toStringAsFixed(0),
  );
  late final TextEditingController yCtrl = TextEditingController(
    text: el.y.toStringAsFixed(0),
  );
  late final TextEditingController wCtrl = TextEditingController(
    text: el.width.toStringAsFixed(0),
  );
  late final TextEditingController hCtrl = TextEditingController(
    text: el.height.toStringAsFixed(0),
  );
  late final TextEditingController rotCtrl = TextEditingController(
    text: (el.rotation * 180 / math.pi).toStringAsFixed(0),
  );

  bool _fieldsDirty = false;

  @override
  void dispose() {
    // Dismissing the sheet (swipe down / barrier) should not drop typed values.
    if (_tab == 2 && _fieldsDirty) {
      final apply = _fieldMutation();
      WidgetsBinding.instance.addPostFrameCallback((_) => widget.mutate(apply));
    }
    xCtrl.dispose();
    yCtrl.dispose();
    wCtrl.dispose();
    hCtrl.dispose();
    rotCtrl.dispose();
    super.dispose();
  }

  double? _read(TextEditingController c) => double.tryParse(c.text.trim());

  void _syncControllers() {
    xCtrl.text = el.x.toStringAsFixed(0);
    yCtrl.text = el.y.toStringAsFixed(0);
    wCtrl.text = el.width.toStringAsFixed(0);
    hCtrl.text = el.height.toStringAsFixed(0);
    rotCtrl.text = (el.rotation * 180 / math.pi).toStringAsFixed(0);
  }

  /// Applies the Advanced fields (aspect-locked when the ratio lock is on).
  void _applyFields() {
    widget.mutate(_fieldMutation());
    _fieldsDirty = false;
    _syncControllers();
  }

  /// Mutation applying the Advanced fields, aspect-locked when locked.
  void Function() _fieldMutation() {
    final x = _read(xCtrl);
    final y = _read(yCtrl);
    var w = _read(wCtrl);
    var h = _read(hCtrl);
    final rot = _read(rotCtrl);
    final oldW = el.width;
    final oldH = el.height;
    if (w != null && h == null && el.lockAspect && oldW > 0) {
      h = (w.clamp(20.0, 10000.0) / oldW) * oldH;
    } else if (h != null && w == null && el.lockAspect && oldH > 0) {
      w = (h.clamp(20.0, 10000.0) / oldH) * oldW;
    } else if (w != null &&
        h != null &&
        el.lockAspect &&
        oldW > 0 &&
        oldH > 0) {
      // Both edited while locked: follow the width.
      final clampedW = w.clamp(20.0, 10000.0);
      if ((clampedW - oldW).abs() >= (h.clamp(20.0, 10000.0) - oldH).abs()) {
        h = (clampedW / oldW) * oldH;
      } else {
        w = (h.clamp(20.0, 10000.0) / oldH) * oldW;
      }
    }
    return () {
      if (x != null) el.x = x;
      if (y != null) el.y = y;
      if (w != null) el.width = w.clamp(20.0, 10000.0);
      if (h != null) el.height = h.clamp(20.0, 10000.0);
      if (rot != null) el.rotation = rot * math.pi / 180;
    };
  }

  void _switchTab(int tab) {
    if (tab == _tab) return;
    if (_tab == 2) _applyFields();
    setState(() => _tab = tab);
  }

  void _align(double? x, double? y) {
    widget.mutate(() {
      if (x != null) el.x = x;
      if (y != null) el.y = y;
    });
    _syncControllers();
    setState(() {});
  }

  Widget _actionButton({
    required IconData icon,
    required String label,
    required VoidCallback onTap,
  }) {
    final scheme = Theme.of(context).colorScheme;
    return Expanded(
      child: Material(
        color: scheme.surfaceContainerHighest,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.circular(12),
          side: BorderSide(color: scheme.outlineVariant),
        ),
        child: InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: onTap,
          child: SizedBox(
            height: 48,
            child: Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(icon, size: 20, color: scheme.onSurface),
                const SizedBox(width: 8),
                Text(
                  label,
                  style: TextStyle(
                    fontWeight: FontWeight.w500,
                    color: scheme.onSurface,
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildArrange() {
    final theme = Theme.of(context);
    Widget row(Widget left, Widget right) =>
        Row(children: [left, const SizedBox(width: 10), right]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(
          _actionButton(
            icon: TablerIcons.arrowUp,
            label: 'Forward',
            onTap: () {
              widget.onForward();
              setState(() {});
            },
          ),
          _actionButton(
            icon: TablerIcons.arrowDown,
            label: 'Backward',
            onTap: () {
              widget.onBackward();
              setState(() {});
            },
          ),
        ),
        const SizedBox(height: 10),
        row(
          _actionButton(
            icon: TablerIcons.stackFront,
            label: 'To front',
            onTap: () {
              widget.onToFront();
              setState(() {});
            },
          ),
          _actionButton(
            icon: TablerIcons.stackBack,
            label: 'To back',
            onTap: () {
              widget.onToBack();
              setState(() {});
            },
          ),
        ),
        const SizedBox(height: 4),
        Text(
          'Layer order',
          style: theme.textTheme.labelSmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      ],
    );
  }

  Widget _buildAlign() {
    final width = widget.designWidth;
    final height = widget.designHeight;
    Widget row(Widget left, Widget right) =>
        Row(children: [left, const SizedBox(width: 10), right]);
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        row(
          _actionButton(
            icon: TablerIcons.layoutAlignLeft,
            label: 'Top',
            onTap: () => _align(null, 0),
          ),
          _actionButton(
            icon: TablerIcons.layoutAlignTop,
            label: 'Left',
            onTap: () => _align(0, null),
          ),
        ),
        const SizedBox(height: 10),
        row(
          _actionButton(
            icon: TablerIcons.layoutAlignCenter,
            label: 'Middle',
            onTap: () => _align(null, (height - el.height) / 2),
          ),
          _actionButton(
            icon: TablerIcons.layoutAlignMiddle,
            label: 'Center',
            onTap: () => _align((width - el.width) / 2, null),
          ),
        ),
        const SizedBox(height: 10),
        row(
          _actionButton(
            icon: TablerIcons.layoutAlignRight,
            label: 'Bottom',
            onTap: () => _align(null, height - el.height),
          ),
          _actionButton(
            icon: TablerIcons.layoutAlignBottom,
            label: 'Right',
            onTap: () => _align(width - el.width, null),
          ),
        ),
      ],
    );
  }

  Widget _field(
    String label,
    TextEditingController ctrl,
    String suffix, {
    Key? fieldKey,
  }) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          label,
          style: const TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        const SizedBox(height: 4),
        SizedBox(
          height: 42,
          child: TextField(
            key: fieldKey,
            controller: ctrl,
            keyboardType: const TextInputType.numberWithOptions(
              decimal: true,
              signed: true,
            ),
            inputFormatters: [
              FilteringTextInputFormatter.allow(RegExp(r'[-0-9.]')),
            ],
            style: const TextStyle(fontSize: 14),
            decoration: InputDecoration(
              isDense: true,
              filled: true,
              fillColor: Theme.of(context).colorScheme.surfaceContainerHighest,
              contentPadding: const EdgeInsets.symmetric(
                horizontal: 10,
                vertical: 8,
              ),
              suffixText: suffix,
              suffixStyle: const TextStyle(fontSize: 12),
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
              enabledBorder: OutlineInputBorder(
                borderRadius: BorderRadius.circular(10),
                borderSide: BorderSide(
                  color: Theme.of(context).colorScheme.outlineVariant,
                ),
              ),
            ),
            onChanged: (_) => _fieldsDirty = true,
            onSubmitted: (_) {
              _applyFields();
              setState(() {});
            },
          ),
        ),
      ],
    );
  }

  Widget _ratioControl() {
    final scheme = Theme.of(context).colorScheme;
    final locked = el.lockAspect;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        const Text(
          'Ratio',
          style: TextStyle(fontWeight: FontWeight.w600, fontSize: 12),
        ),
        const SizedBox(height: 4),
        Tooltip(
          message: locked ? 'Unlock ratio' : 'Lock ratio',
          child: Material(
            color: scheme.surfaceContainerHighest,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(10),
              side: BorderSide(color: scheme.outlineVariant),
            ),
            child: InkWell(
              borderRadius: BorderRadius.circular(10),
              onTap: () {
                widget.mutate(() => el.lockAspect = !el.lockAspect);
                setState(() {});
              },
              child: SizedBox(
                height: 42,
                child: Center(
                  child: Icon(
                    locked ? TablerIcons.lock : TablerIcons.lockOpen,
                    size: 20,
                    color: colors(locked),
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }

  Color colors(bool locked) {
    final scheme = Theme.of(context).colorScheme;
    return locked ? scheme.primary : scheme.onSurfaceVariant;
  }

  Widget _buildAdvanced() {
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          crossAxisAlignment: CrossAxisAlignment.end,
          children: [
            Expanded(
              child: _field(
                'Width',
                wCtrl,
                'px',
                fieldKey: const ValueKey('pos-width'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'Height',
                hCtrl,
                'px',
                fieldKey: const ValueKey('pos-height'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(child: _ratioControl()),
          ],
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: _field(
                'X',
                xCtrl,
                'px',
                fieldKey: const ValueKey('pos-x'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'Y',
                yCtrl,
                'px',
                fieldKey: const ValueKey('pos-y'),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: _field(
                'Rotate',
                rotCtrl,
                '°',
                fieldKey: const ValueKey('pos-rotate'),
              ),
            ),
          ],
        ),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    const tabs = ['Arrange', 'Align', 'Advanced'];
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 12, 16, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Center(
                child: Text(
                  'Position',
                  style: theme.textTheme.titleLarge,
                ),
              ),
              const SizedBox(height: 12),
              SmoothTabView(
                child: KeyedSubtree(
                  key: ValueKey(_tab),
                  child: switch (_tab) {
                    0 => _buildArrange(),
                    1 => _buildAlign(),
                    _ => _buildAdvanced(),
                  },
                ),
              ),
              const SizedBox(height: 12),
              Row(
                children: [
                  for (final (i, label) in tabs.indexed)
                    Expanded(
                      child: Center(
                        child: GestureDetector(
                          key: ValueKey('pos-tab-$i'),
                          behavior: HitTestBehavior.opaque,
                          onTap: () => _switchTab(i),
                          child: AnimatedContainer(
                            duration: const Duration(milliseconds: 180),
                            curve: Curves.easeOutCubic,
                            padding: const EdgeInsets.symmetric(
                              horizontal: 14,
                              vertical: 8,
                            ),
                            decoration: BoxDecoration(
                              color: _tab == i
                                  ? theme.colorScheme.primary.withValues(
                                      alpha: .12,
                                    )
                                  : Colors.transparent,
                              borderRadius: BorderRadius.circular(20),
                            ),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 180),
                                curve: Curves.easeOutCubic,
                                style: (theme.textTheme.bodyMedium ??
                                        const TextStyle())
                                    .copyWith(
                                  fontWeight: _tab == i
                                      ? FontWeight.w600
                                      : FontWeight.w500,
                                  color: _tab == i
                                      ? theme.colorScheme.primary
                                      : theme.colorScheme.onSurfaceVariant,
                                ),
                                child: Text(label),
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
      ),
    );
  }
}
