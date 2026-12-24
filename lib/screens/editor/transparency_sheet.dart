import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

import '../../models/editor_element.dart';
import '../../widgets/editor_slider.dart';

/// Reusable transparency control body rendered either inside a docked panel
/// above the contextual bar or inside [showTransparencySheet].
class TransparencyPanel extends StatefulWidget {
  const TransparencyPanel({
    super.key,
    required this.element,
    required this.mutate,
    required this.liveUpdate,
    required this.startGesture,
    required this.endGesture,
  });

  final EditorElement element;
  final void Function(void Function()) mutate;
  final void Function(EditorElement) liveUpdate;
  final void Function() startGesture;
  final void Function() endGesture;

  @override
  State<TransparencyPanel> createState() => _TransparencyPanelState();
}

class _TransparencyPanelState extends State<TransparencyPanel> {
  double _opacityFor(int transparency) =>
      (1 - transparency.clamp(0, 100) / 100).clamp(0.0, 1.0);

  int _transparencyOf(double opacity) =>
      ((1 - opacity.clamp(0.0, 1.0)) * 100).round();

  void _step(int delta) {
    final pct = _transparencyOf(widget.element.opacity);
    widget.mutate(() {
      widget.element.opacity = _opacityFor(pct + delta);
    });
    setState(() {});
  }

  @override
  Widget build(BuildContext context) {
    final pct = _transparencyOf(widget.element.opacity);
    return Padding(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 18),
      child: EditorSlider(
        label: 'Transparency',
        valueText: '$pct%',
        sliderKey: const ValueKey('transparency-slider'),
        value: pct.toDouble(),
        min: 0,
        max: 100,
        divisions: 100,
        leading: _StepButton(
          icon: Icons.remove,
          tooltip: 'Less transparent',
          onTap: pct <= 0 ? null : () => _step(-1),
        ),
        trailing: _StepButton(
          icon: Icons.add,
          tooltip: 'More transparent',
          onTap: pct >= 100 ? null : () => _step(1),
        ),
        onChangeStart: (_) => widget.startGesture(),
        onChanged: (v) {
          widget.element.opacity = _opacityFor(v.round());
          widget.liveUpdate(widget.element);
          setState(() {});
        },
        onChangeEnd: (_) => widget.endGesture(),
      ),
    );
  }
}

/// Canva-style transparency sheet for [element]. The scale runs 0 (opaque) to
/// 100 (invisible) with minus/plus steppers either side.
///
/// [mutate] applies a discrete step as one undoable change, [liveUpdate]
/// coalesces slider drags into the active gesture opened by [startGesture]
/// and closed by [endGesture].
Future<void> showTransparencySheet(
  BuildContext context, {
  required EditorElement element,
  required void Function(void Function()) mutate,
  required void Function(EditorElement) liveUpdate,
  required void Function() startGesture,
  required void Function() endGesture,
}) {
  return GlassModalSheet.show<void>(
    barrierColor: Colors.transparent,
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (sheetContext) => Material(
      type: MaterialType.transparency,
      child: TransparencyPanel(
        element: element,
        mutate: mutate,
        liveUpdate: liveUpdate,
        startGesture: startGesture,
        endGesture: endGesture,
      ),
    ),
  );
}

/// Circular minus/plus stepper used beside sliders in editor sheets.
class _StepButton extends StatelessWidget {
  const _StepButton({
    required this.icon,
    required this.tooltip,
    required this.onTap,
  });

  final IconData icon;
  final String tooltip;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final enabled = onTap != null;
    return Tooltip(
      message: tooltip,
      child: Material(
        color: Colors.white,
        shape: CircleBorder(
          side: BorderSide(
            color: enabled ? Colors.black26 : const Color(0xFFE5E7EB),
          ),
        ),
        child: InkWell(
          customBorder: const CircleBorder(),
          onTap: onTap,
          child: SizedBox(
            width: 40,
            height: 40,
            child: Icon(
              icon,
              size: 20,
              color: enabled ? Colors.black : Colors.black26,
            ),
          ),
        ),
      ),
    );
  }
}
