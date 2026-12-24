import 'dart:async';

import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';

/// Nudge panel: four arrow buttons that move the selection one design pixel
/// per step. Holding a button keeps moving in that direction smoothly.
class NudgeSheet extends StatefulWidget {
  const NudgeSheet({
    super.key,
    required this.onStep,
    required this.onStart,
    required this.onEnd,
    this.onClose,
  });

  /// One nudge in unit steps: dx/dy are -1, 0, or 1.
  final void Function(double dx, double dy) onStep;
  final VoidCallback onStart;
  final VoidCallback onEnd;
  final VoidCallback? onClose;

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
    return GlassModalSheet.show<void>(
      barrierColor: Colors.transparent,
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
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
  }) {
    return Tooltip(
      message: tooltip,
      // Listener (not GestureDetector) so the first step fires on the touch
      // itself instead of waiting out the tap-down recognizer delay.
      child: Listener(
        behavior: HitTestBehavior.opaque,
        onPointerDown: (_) => _start(dx, dy),
        onPointerUp: (_) => _stop(),
        onPointerCancel: (_) => _stop(),
        child: Container(
          width: 50,
          height: 50,
          decoration: BoxDecoration(
            color: Colors.white,
            borderRadius: BorderRadius.circular(16),
            border: Border.all(color: const Color(0xFFE5E7EB)),
          ),
          child: Icon(icon, size: 24, color: Colors.black),
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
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
                    onPressed: () {
                      final close = widget.onClose;
                      if (close != null) {
                        close();
                      } else {
                        Navigator.of(context).pop();
                      }
                    },
                    icon: const Icon(Icons.check),
                  ),
                ],
              ),
              const SizedBox(height: 4),
              Row(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  _arrow(
                    icon: Icons.arrow_back,
                    tooltip: 'Left',
                    dx: -1,
                    dy: 0,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: Icons.arrow_upward,
                    tooltip: 'Up',
                    dx: 0,
                    dy: -1,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: Icons.arrow_downward,
                    tooltip: 'Down',
                    dx: 0,
                    dy: 1,
                  ),
                  const SizedBox(width: 12),
                  _arrow(
                    icon: Icons.arrow_forward,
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
