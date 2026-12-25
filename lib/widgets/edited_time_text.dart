import 'dart:async';

import 'package:flutter/material.dart';

import '../services/template_suggestions.dart';

/// Displays a draft's relative edit time (e.g. "Edited just now") and updates
/// automatically at each label boundary with a smooth fade + slide transition.
class EditedTimeText extends StatefulWidget {
  const EditedTimeText({
    super.key,
    required this.updatedAt,
    this.style,
    this.clock,
  });

  final DateTime updatedAt;
  final TextStyle? style;

  /// Optional clock override for deterministic tests; defaults to [DateTime.now].
  final DateTime Function()? clock;

  @override
  State<EditedTimeText> createState() => _EditedTimeTextState();
}

class _EditedTimeTextState extends State<EditedTimeText>
    with WidgetsBindingObserver {
  Timer? _timer;
  late String _label;

  DateTime _now() => (widget.clock ?? DateTime.now)();

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    _refresh(notify: false);
  }

  @override
  void didUpdateWidget(covariant EditedTimeText oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.updatedAt != widget.updatedAt ||
        oldWidget.clock != widget.clock) {
      _refresh(notify: false);
    }
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state == AppLifecycleState.resumed && mounted) {
      _refresh(notify: true);
    }
  }

  void _refresh({required bool notify}) {
    _timer?.cancel();
    final now = _now();
    final nextLabel = TemplateSuggestions.editedLabel(
      widget.updatedAt,
      now: now,
    );
    if (notify && nextLabel != _label && mounted) {
      setState(() => _label = nextLabel);
    } else {
      _label = nextLabel;
    }
    _scheduleNext(now);
  }

  void _scheduleNext(DateTime now) {
    final delay = _delayUntilNextChange(widget.updatedAt, now);
    _timer = Timer(delay, () {
      if (mounted) _refresh(notify: true);
    });
  }

  /// Exact delay until [TemplateSuggestions.editedLabel] rolls over.
  static Duration _delayUntilNextChange(DateTime updatedAt, DateTime now) {
    final diff = now.difference(updatedAt);
    final Duration nextBoundary;
    if (diff.isNegative) {
      nextBoundary = const Duration(minutes: 1);
      return updatedAt.difference(now) + nextBoundary;
    } else if (diff.inMinutes < 60) {
      nextBoundary = Duration(minutes: diff.inMinutes + 1);
    } else if (diff.inHours < 24) {
      nextBoundary = Duration(hours: diff.inHours + 1);
    } else if (diff.inDays < 7) {
      nextBoundary = Duration(days: diff.inDays + 1);
    } else {
      final weeks = diff.inDays ~/ 7;
      nextBoundary = Duration(days: (weeks + 1) * 7);
    }
    final remaining = nextBoundary - diff;
    // Clamp slightly past zero to avoid busy-looping at rounding boundaries.
    const maxSleep = Duration(days: 1);
    if (remaining <= const Duration(milliseconds: 50)) {
      return const Duration(milliseconds: 250);
    }
    return remaining > maxSleep ? maxSleep : remaining;
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return ClipRect(
      child: AnimatedSwitcher(
        duration: const Duration(milliseconds: 280),
        switchInCurve: Curves.easeOutCubic,
        switchOutCurve: Curves.easeInCubic,
        layoutBuilder: (currentChild, previousChildren) {
          return Stack(
            alignment: Alignment.centerLeft,
            children: [
              ...previousChildren,
              ?currentChild,
            ],
          );
        },
        transitionBuilder: (child, animation) {
          final isIncoming = child.key == ValueKey<String>(_label);
          final offsetTween = isIncoming
              ? Tween<Offset>(begin: const Offset(0, 0.3), end: Offset.zero)
              : Tween<Offset>(begin: const Offset(0, -0.3), end: Offset.zero);
          return FadeTransition(
            opacity: animation,
            child: SlideTransition(
              position: offsetTween.animate(animation),
              child: child,
            ),
          );
        },
        child: Text(
          _label,
          key: ValueKey<String>(_label),
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: widget.style,
        ),
      ),
    );
  }
}
