import 'dart:async';

import 'package:flutter/material.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../../widgets/canvas_popup.dart';

/// Nudge panel: four arrow buttons that move the selection one design pixel
/// per step. Holding a button keeps moving in that direction smoothly.
class NudgeSheet extends StatefulWidget {
  const NudgeSheet({
    super.key,
    required this.onStep,
    required this.onStart,
    required this.onEnd,
    this.inline = false,
  });

  /// One nudge in unit steps: dx/dy are -1, 0, or 1.
  final void Function(double dx, double dy) onStep;
  final VoidCallback onStart;
  final VoidCallback onEnd;

  /// When true, renders as a compact floating card above the selection bar.
  final bool inline;

  /// Design pixels moved per step.
  static const double step = 1;

  /// Delay before a held button starts repeating, then the repeat interval.
  static const holdDelay = Duration(milliseconds: 350);
  static const repeatInterval = Duration(milliseconds: 45);

  static Future<void> show(
    BuildContext context, {
    required void Function(double dx, double dy) onStep,
    required VoidCallback onStart,
    required VoidCallback onEnd,
  }) {
    return showCanvasGlassPopup<void>(
      context: context,
      scrollable: true,
      builder: (_) =>
          NudgeSheet(onStep: onStep, onStart: onStart, onEnd: onEnd),
    );
  }

  @override
  State<NudgeSheet> createState() => _NudgeSheetState();
}

class _NudgeSheetState extends State<NudgeSheet> {
  Timer? _delay;
  Timer? _repeat;
  bool _holding = false;

  void _start(double dx, double dy) {
    _stop();
    _holding = true;
    widget.onStart();
    widget.onStep(dx, dy);
    _delay = Timer(NudgeSheet.holdDelay, () {
      _repeat = Timer.periodic(NudgeSheet.repeatInterval, (_) {
        widget.onStep(dx, dy);
      });
    });
  }

  void _stop() {
    _delay?.cancel();
    _delay = null;
    _repeat?.cancel();
    _repeat = null;
    if (_holding) {
      _holding = false;
      widget.onEnd();
    }
  }

  @override
  void dispose() {
    _delay?.cancel();
    _repeat?.cancel();
    if (_holding) {
      _holding = false;
      widget.onEnd();
    }
    super.dispose();
  }

  Widget _arrow({
    required IconData icon,
    required String tooltip,
    required double dx,
    required double dy,
    bool expanded = false,
  }) {
    final button = Tooltip(
      message: tooltip,
      // Listener (not GestureDetector) so the first step fires on the touch
      // itself instead of waiting out the tap-down recognizer delay.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _start(dx, dy),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: Container(
          width: expanded ? null : 50,
          height: expanded ? 44 : 50,
          decoration: BoxDecoration(
            color: Theme.of(context).colorScheme.surfaceContainerHighest,
            borderRadius: BorderRadius.circular(expanded ? 14 : 16),
            border: Border.all(
              color: Theme.of(context).colorScheme.outlineVariant,
            ),
          ),
          child: Icon(
            icon,
            size: expanded ? 20 : 24,
            color: Theme.of(context).colorScheme.onSurface,
          ),
        ),
      ),
    );
    return expanded ? Expanded(child: button) : button;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    if (widget.inline) {
      final isDark = theme.brightness == Brightness.dark;
      return Padding(
        padding: const EdgeInsets.fromLTRB(12, 0, 12, 4),
        child: Container(
          decoration: BoxDecoration(
            color: isDark ? const Color(0xFF20222A) : Colors.white,
            borderRadius: BorderRadius.circular(24),
            border: Border.all(color: theme.colorScheme.outlineVariant),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: isDark ? .32 : .08),
                blurRadius: 18,
                offset: const Offset(0, 6),
              ),
            ],
          ),
          padding: const EdgeInsets.fromLTRB(18, 12, 18, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Nudge',
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w500,
                  color: theme.colorScheme.onSurface,
                ),
              ),
              const SizedBox(height: 8),
              Row(
                children: [
                  _arrow(
                    icon: TablerIcons.arrowLeft,
                    tooltip: 'Left',
                    dx: -1,
                    dy: 0,
                    expanded: true,
                  ),
                  const SizedBox(width: 10),
                  _arrow(
                    icon: TablerIcons.arrowUp,
                    tooltip: 'Up',
                    dx: 0,
                    dy: -1,
                    expanded: true,
                  ),
                  const SizedBox(width: 10),
                  _arrow(
                    icon: TablerIcons.arrowDown,
                    tooltip: 'Down',
                    dx: 0,
                    dy: 1,
                    expanded: true,
                  ),
                  const SizedBox(width: 10),
                  _arrow(
                    icon: TablerIcons.arrowRight,
                    tooltip: 'Right',
                    dx: 1,
                    dy: 0,
                    expanded: true,
                  ),
                ],
              ),
            ],
          ),
        ),
      );
    }
    return Material(
      type: MaterialType.transparency,
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(20, 6, 20, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Row(
                children: [
                  const SizedBox(width: 44),
                  Expanded(
                    child: Center(
                      child: Text('Nudge', style: theme.textTheme.titleLarge),
                    ),
                  ),
                  IconButton(
                    tooltip: 'Done',
                    onPressed: () => Navigator.of(context).pop(),
                    icon: const Icon(TablerIcons.check),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _arrow(
                    icon: TablerIcons.arrowLeft,
                    tooltip: 'Left',
                    dx: -1,
                    dy: 0,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: TablerIcons.arrowUp,
                    tooltip: 'Up',
                    dx: 0,
                    dy: -1,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: TablerIcons.arrowDown,
                    tooltip: 'Down',
                    dx: 0,
                    dy: 1,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: TablerIcons.arrowRight,
                    tooltip: 'Right',
                    dx: 1,
                    dy: 0,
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
