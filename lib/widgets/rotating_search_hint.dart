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

class _RotatingSearchHintState extends State<RotatingSearchHint>
    with SingleTickerProviderStateMixin {
  Timer? _timer;
  late final AnimationController _anim = AnimationController(
    vsync: this,
    duration: const Duration(milliseconds: 560),
    value: 1,
  )..addStatusListener((status) {
      if (status == AnimationStatus.completed && mounted && _prevIndex != null) {
        setState(() => _prevIndex = null);
      }
    });
  late final Animation<double> _progress = CurvedAnimation(
    parent: _anim,
    curve: Curves.easeInOutCubic,
  );
  late final Animation<double> _outOpacity = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.0, 0.45, curve: Curves.easeOut),
  ).drive(Tween<double>(begin: 1.0, end: 0.0));
  late final Animation<double> _inOpacity = CurvedAnimation(
    parent: _anim,
    curve: const Interval(0.32, 1.0, curve: Curves.easeOutCubic),
  );
  late final Animation<Offset> _outSlide = Tween<Offset>(
    begin: Offset.zero,
    end: const Offset(0, -0.45),
  ).animate(_progress);
  late final Animation<Offset> _inSlide = Tween<Offset>(
    begin: const Offset(0, 0.45),
    end: Offset.zero,
  ).animate(_progress);

  int _index = 0;
  int? _prevIndex;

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
      _prevIndex = null;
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
      _prevIndex = null;
      _anim.value = 1;
      return;
    }
    if (_timer != null) return;
    _timer = Timer.periodic(widget.interval, (_) {
      if (!mounted || widget.controller.text.isNotEmpty) {
        _timer?.cancel();
        _timer = null;
        return;
      }
      // Skip advancing hidden IndexedStack tabs or covered routes so they
      // don't churn setState every few seconds off-screen.
      if (!TickerMode.valuesOf(context).enabled) return;
      setState(() {
        _prevIndex = _index % widget.hints.length;
        _index = (_index + 1) % widget.hints.length;
      });
      _anim.forward(from: 0);
    });
  }

  @override
  void dispose() {
    widget.controller.removeListener(_onTextChanged);
    _timer?.cancel();
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.hints.isEmpty) return const SizedBox.shrink();
    final safeIndex = _index % widget.hints.length;
    final currentHint = widget.hints[safeIndex];
    final prevHint = _prevIndex == null
        ? null
        : widget.hints[_prevIndex! % widget.hints.length];

    return ValueListenableBuilder<TextEditingValue>(
      valueListenable: widget.controller,
      builder: (context, value, _) {
        if (value.text.isNotEmpty) return const SizedBox.shrink();
        final showPrev = prevHint != null;
        return IgnorePointer(
          child: ClipRect(
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 2),
              child: Stack(
                alignment: Alignment.centerLeft,
                children: [
                  if (showPrev)
                    FadeTransition(
                      opacity: _outOpacity,
                      child: SlideTransition(
                        position: _outSlide,
                        child: Text(
                          prevHint,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: widget.style,
                        ),
                      ),
                    ),
                  FadeTransition(
                    opacity: _inOpacity,
                    child: SlideTransition(
                      position: _inSlide,
                      child: Text(
                        currentHint,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: widget.style,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}
