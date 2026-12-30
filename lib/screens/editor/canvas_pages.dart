part of '../canvas_screen.dart';

extension _CanvasPagesExt on _CanvasScreenState {
  void _animatePageSwipeTo(
    double target, {
    required Duration duration,
    required Curve curve,
    VoidCallback? onComplete,
  }) {
    _pageSwipeOnComplete = onComplete;
    _pageSwipeFrom = _pageSwipeDx.value;
    _pageSwipeTo = target;
    _pageSwipeAnim
      ..duration = duration
      ..reset()
      ..animateTo(1.0, curve: curve);
  }


  void _syncActivePage() {
    final current = _pages[_pageIndex];
    _pages[_pageIndex] = CanvasPage(
      elements: _elements.map((e) => e.copy()).toList(),
      backgroundColor: _background,
      backgroundGradientEnd: _backgroundGradientEnd,
      backgroundImagePath: _backgroundImagePath,
      audioPath: current.audioPath,
      audioLabel: current.audioLabel,
      audioVolume: current.audioVolume,
    );
  }

  void _loadPageIntoActive(int index) {
    final target = index.clamp(0, _pages.length - 1);
    final page = _pages[target];
    _pageIndex = target;
    _draft = _draft.copyWith(
      elements: page.elements.map((e) => e.copy()).toList(),
      backgroundColor: page.backgroundColor,
      backgroundGradientEnd: page.backgroundGradientEnd,
      clearBackgroundGradient: page.backgroundGradientEnd == null,
      backgroundImagePath: page.backgroundImagePath,
      clearBackgroundImage: page.backgroundImagePath == null,
    );
    _background = page.backgroundColor;
    _backgroundGradientEnd = page.backgroundGradientEnd;
    _backgroundImagePath = page.backgroundImagePath;
    _selectedIds.clear();
    _cropId = null;
    _canvasSelected = false;
    _colorStripVisible = false;
    _strokeColorStripVisible = false;
    _fontStripVisible = false;
    _inlineSlider = null;
    _guides = const [];
    _zoom.value = Matrix4.identity();
    _isZoomedIn = false;
    _stopVideoPlayback();
    _videoPlayheadMs.value = 0;
    unawaited(_syncPhotoColors());
  }

  void _switchToPage(int index) {
    if (index == _pageIndex || index < 0 || index >= _pages.length) return;
    _syncActivePage();
    _applyState(() => _loadPageIntoActive(index));
    _canvasTick.value++;
  }

  void _addPage({int? afterIndex}) {
    _syncActivePage();
    _mutate(() {
      final insertAt = CanvasPageOps.insertBlankAfter(
        _pages,
        afterIndex ?? _pageIndex,
      );
      _loadPageIntoActive(insertAt);
    });
    _canvasTick.value++;
  }

  void _duplicatePage(int index) {
    _syncActivePage();
    _mutate(() {
      final insertAt = CanvasPageOps.duplicateAt(_pages, index);
      _loadPageIntoActive(insertAt);
    });
    _canvasTick.value++;
  }

  void _deletePage(int index) {
    if (_pages.length <= 1) return;
    _syncActivePage();
    _mutate(() {
      final nextIndex = CanvasPageOps.deleteAt(_pages, index);
      if (nextIndex != null) _loadPageIntoActive(nextIndex);
    });
    _canvasTick.value++;
  }

  Future<void> _openPagesOverview() async {
    if (_pagesOverviewOpen || !mounted) return;
    _pagesOverviewOpen = true;
    _syncActivePage();
    _zoom.value = Matrix4.identity();
    _isZoomedIn = false;
    try {
      await Navigator.of(context).push<void>(
        PageRouteBuilder<void>(
          fullscreenDialog: true,
          transitionDuration: const Duration(milliseconds: 220),
          reverseTransitionDuration: const Duration(milliseconds: 180),
          transitionsBuilder: (context, animation, secondaryAnimation, child) {
            final curved = CurvedAnimation(
              parent: animation,
              curve: Curves.easeOutCubic,
              reverseCurve: Curves.easeInCubic,
            );
            return FadeTransition(
              opacity: curved,
              child: ScaleTransition(
                scale: Tween<double>(begin: 0.94, end: 1.0).animate(curved),
                child: child,
              ),
            );
          },
          pageBuilder: (routeContext, _, _) => StatefulBuilder(
            builder: (context, setModalState) => PagesOverviewScreen(
              pages: _pages,
              currentIndex: _pageIndex,
              designWidth: _draft.width,
              designHeight: _draft.height,
              onSelect: (idx) {
                _switchToPage(idx);
                Navigator.of(routeContext).pop();
              },
              onAdd: () {
                _addPage(afterIndex: _pages.length - 1);
                setModalState(() {});
              },
              onDuplicate: (idx) {
                _duplicatePage(idx);
                setModalState(() {});
              },
              onDelete: (idx) {
                _deletePage(idx);
                setModalState(() {});
              },
              onClose: () => Navigator.of(routeContext).pop(),
            ),
          ),
        ),
      );
    } finally {
      _pagesOverviewOpen = false;
      if (mounted) _applyState(() {});
    }
  }

}
