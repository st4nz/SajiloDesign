import 'dart:async';

import 'package:flutter/material.dart';

/// Rotating placeholder hints for the Home search bar.
const homeSearchHints = <String>[
  'Search templates, drafts & logos',
  'Try "red news" or "maroon wedding"',
  'Try "samachar" or "bihe"',
  'Try "portrait", "landscape" or "A4"',
  'Try "1080x1350" or "resume"',
  'Try "Nepal", "Arsenal" or "cricket"',
];

/// Rotating placeholder hints for template search bars.
const templateSearchHints = <String>[
  'Search templates',
  'Try "crimson news" or "dark quote"',
  'Try "bihe", "vivah" or "wedding"',
  'Try "portrait", "landscape" or "A4"',
  'Try "1080x1350" or "resume"',
  'Try "cricket" or "fact check"',
];

/// Rotating placeholder hints for the Library search bar.
const librarySearchHints = <String>[
  'Search drafts & saved templates',
  'Try a draft name or category',
  'Try "news", "resume" or "wedding"',
  'Try a saved color like "maroon"',
];

/// Overlay placeholder that smoothly cycles through [hints] while [controller]
/// is empty, hiding immediately as soon as the user starts typing.
class RotatingSearchHint extends StatefulWidget {
  const RotatingSearchHint({
    super.key,
    required this.controller,
    required this.hints,
    this.style,
    this.interval = const Duration(milliseconds: 3000),
  });

  final TextEditingController controller;
  final List<String> hints;
  final TextStyle? style;
  final Duration interval;

  @override
  State<RotatingSearchHint> createState() => _RotatingSearchHintState();
}

class _RotatingSearchHintState extends State<RotatingSearchHint> {
  Timer? _timer;
  int _index = 0;

  @override
  void initState() {
    super.initState();
    widget.controller.addListener(_onTextChanged);
    _syncTimer();
  }

  @override
  void didUpdateWidget(covariant RotatingSearchHint oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.controller != widget.controller) {
      oldWidget.controller.removeListener(_onTextChanged);
      widget.controller.addListener(_onTextChanged);
    }
    if (oldWidget.hints.length != widget.hints.length &&
        _index >= widget.hints.length) {
      _index = 0;
    }
    if (oldWidget.controller != widget.controller ||
        oldWidget.hints.length != widget.hints.length ||
        oldWidget.interval != widget.interval) {
      _syncTimer();
    }
  }

  void _onTextChanged() {
    _syncTimer();
  }

  void _syncTimer() {
    final shouldRun =
        widget.controller.text.isEmpty && widget.hints.length > 1;
    if (!shouldRun) {
      _timer?.cancel();
      _timer = null;
      return;
    }
    if (_timer != null) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || widget.controller.text.isNotEmpty) {
        _timer?.cancel();
        _timer = null;
        return;
      }
      setState(() {
        _index = (_index + 1) % widget.hints.length;
      });
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _timer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hints.isEmpty) return const SizedBox.shrink();
    final safeIndex = _index % widget.hints.length;
    final hint = widget.hints[safeIndex];

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        if (value.text.isNotEmpty) return const SizedBox.shrink();
        return IgnorePointer(
          child: ClipRect(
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
                final isIncoming = child.key == ValueKey<String>(hint);
                final offsetTween = isIncoming
                    ? Tween<Offset>(
                        begin: const Offset(0, 0.35),
                        end: Offset.zero,
                      )
                    : Tween<Offset>(
                        begin: const Offset(0, -0.35),
                        end: Offset.zero,
                      );
                return FadeTransition(
                  opacity: animation,
                  child: SlideTransition(
                    position: offsetTween.animate(animation),
                    child: child,
                  ),
                );
              },
              child: Text(
                hint,
                key: ValueKey<String>(hint),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: widget.style,
              ),
            ),
          ),
        );
      },
    );
  }
}
