part of 'element_view.dart';

extension _ElementViewPartsExt on ElementViewState {
  Widget _rotationBadge(EditorElement e) {
    final deg = ((e.rotation * 180 / math.pi).round()) % 360;
    final display = deg > 180 ? deg - 360 : (deg < -180 ? deg + 360 : deg);
    return Positioned(
      left: 0,
      right: 0,
      top: ElementViewState._pad + e.height * widget.scale + 38,
      child: IgnorePointer(
        child: Center(
          child: Transform.rotate(
            angle: -e.rotation,
            child: Container(
              key: const ValueKey('rotation-angle-badge'),
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .78),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                '$display°',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _sizeBadge(EditorElement e) {
    return Positioned(
      left: 0,
      right: 0,
      top: ElementViewState._pad + e.height * widget.scale + 6,
      child: IgnorePointer(
        child: Center(
          child: Transform.rotate(
            angle: -e.rotation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: .72),
                borderRadius: BorderRadius.circular(6),
              ),
              child: Text(
                'h: ${e.height.round()}  w: ${e.width.round()}',
                style: const TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                  fontFeatures: [FontFeature.tabularFigures()],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _handle(Alignment align, double s, String id, double w, double h) {
    final isCorner = align.x != 0 && align.y != 0;
    // Edge handles keep a smaller hit box so they don't swallow taps on the
    // body of short elements.
    final hit = isCorner ? 36.0 : 24.0;
    final half = hit / 2;
    final isVertical = align.x == 0;
    return Positioned(
      left: align.x < 0
          ? ElementViewState._pad - half
          : (align.x == 0 ? ElementViewState._pad + w / 2 - half : null),
      right: align.x > 0 ? ElementViewState._pad - half : null,
      top: align.y < 0
          ? ElementViewState._pad - half
          : (align.y == 0 ? ElementViewState._pad + h / 2 - half : null),
      bottom: align.y > 0 ? ElementViewState._pad - half : null,
      child: GestureDetector(
        key: ValueKey('element-resize-$id'),
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: (_) {
          _startWidth = widget.element.width;
          _startHeight = widget.element.height;
          _startFontSize = widget.element.fontSize;
          widget.onGestureStart();
          widget.onTransforming?.call(true);
          _applyState(() => _sizing = true);
        },
        onPanUpdate: (d) {
          final e = widget.element;
          if (e.locked) return;
          final zoom = widget.getZoomScale();
          final effScale = s * (zoom <= 0 ? 1.0 : zoom);
          // Flutter already transforms DragUpdateDetails.delta into the rotated
          // GestureDetector's local axes, so no inverse rotation is needed here.
          final dx = d.delta.dx / effScale;
          final dy = d.delta.dy / effScale;
          final cos = math.cos(e.rotation);
          final sin = math.sin(e.rotation);
          final oldW = e.width;
          final oldH = e.height;
          var newW = oldW;
          var newH = oldH;
          if (align.x < 0) newW = (oldW - dx).clamp(20.0, 10000.0);
          if (align.x > 0) newW = (oldW + dx).clamp(20.0, 10000.0);
          if (align.y < 0) newH = (oldH - dy).clamp(20.0, 10000.0);
          if (align.y > 0) newH = (oldH + dy).clamp(20.0, 10000.0);
          if (isCorner && e.lockAspect && _startHeight > 0 && _startWidth > 0) {
            newH = (newW * (_startHeight / _startWidth)).clamp(20.0, 10000.0);
          }
          // Shift the center in local space by half the actual size change so
          // clamping at min/max never pushes the element across the canvas.
          final localShiftX = align.x * (newW - oldW) / 2;
          final localShiftY = align.y * (newH - oldH) / 2;
          final newCx = e.x + oldW / 2 + localShiftX * cos - localShiftY * sin;
          final newCy = e.y + oldH / 2 + localShiftX * sin + localShiftY * cos;
          e.width = newW;
          e.height = newH;
          e.x = newCx - newW / 2;
          e.y = newCy - newH / 2;
          if (isCorner &&
              e.type == ElementType.text &&
              _startWidth > 0 &&
              _startHeight > 0 &&
              _startFontSize > 0) {
            final ratio = math.sqrt(
              (e.width / _startWidth) * (e.height / _startHeight),
            );
            e.fontSize = (_startFontSize * ratio).clamp(4.0, 400.0);
          }
          widget.onChanged(e);
        },
        onPanEnd: (_) {
          _applyState(() => _sizing = false);
          widget.onTransforming?.call(false);
          widget.onGestureEnd();
        },
        onPanCancel: () {
          _applyState(() => _sizing = false);
          widget.onTransforming?.call(false);
          widget.onGestureEnd();
        },
        child: SizedBox(
          width: hit,
          height: hit,
          child: _sizing
              ? null
                : Center(
                    child: Container(
                      key: ValueKey('element-resize-dot-$id'),
                      width: isCorner ? 15 : (isVertical ? 22 : 7),
                      height: isCorner ? 15 : (isVertical ? 7 : 22),
                      decoration: BoxDecoration(
                        color: Colors.white,
                        border: Border.all(
                          color: const Color(0xFF2563EB),
                          width: isCorner ? 1.8 : 1.6,
                        ),
                        shape: isCorner ? BoxShape.circle : BoxShape.rectangle,
                        borderRadius: isCorner ? null : BorderRadius.circular(4),
                        boxShadow: [
                          BoxShadow(
                            color: Colors.black.withValues(alpha: 0.18),
                            blurRadius: 4,
                            offset: const Offset(0, 1),
                          ),
                        ],
                      ),
                    ),
                  ),
        ),
      ),
    );
  }

  Widget _rotateHandle(double w) {
    return Positioned(
      left: ElementViewState._pad + w / 2 - 17,
      bottom: 0,
      child: GestureDetector(
        key: const ValueKey('element-rotate-handle'),
        behavior: HitTestBehavior.opaque,
        dragStartBehavior: DragStartBehavior.down,
        onPanStart: _rotateStart,
        onPanUpdate: _rotateUpdate,
        onPanEnd: (_) {
          if (_rotating) _applyState(() => _rotating = false);
          widget.onTransforming?.call(false);
          widget.onGestureEnd();
        },
        onPanCancel: () {
          if (_rotating) _applyState(() => _rotating = false);
          widget.onTransforming?.call(false);
          widget.onGestureEnd();
        },
        child: SizedBox(
          width: 34,
          height: 34,
          child: _sizing
              ? null
              : Center(
                  child: Container(
                    key: const ValueKey('element-rotate-dot'),
                    width: 22,
                    height: 22,
                    decoration: BoxDecoration(
                      color: Colors.white,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.black, width: 1.4),
                      boxShadow: [
                        BoxShadow(
                          color: Colors.black.withValues(alpha: 0.18),
                          blurRadius: 4,
                          offset: const Offset(0, 1),
                        ),
                      ],
                    ),
                    child: const Icon(
                      TablerIcons.rotateClockwise2,
                      size: 13,
                      color: Colors.black,
                    ),
                  ),
                ),
        ),
      ),
    );
  }

  /// Decode photos near their on-screen size instead of full resolution,
  /// which keeps large camera images from janking or running out of memory.
  int _decodeWidth(double w) {
    final dpr = MediaQuery.devicePixelRatioOf(context);
    return (w * dpr).round().clamp(64, 2048);
  }

  /// Photo drawn at [EditorElement.imageZoom] inside the frame, panned by
  /// the offset fields (Alignment -1..1).
  Widget _imageContent(EditorElement e, double w, double h) {
    final zoom = e.imageZoom.clamp(1.0, 4.0);
    final iw = w * zoom;
    final ih = h * zoom;
    final photo = ElementImage(
      path: e.imagePath,
      width: iw,
      height: ih,
      fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
      cacheWidth: _decodeWidth(iw),
      fallbackColor: e.color,
    );
    if (zoom <= 1.001) return photo;
    return ClipRect(
      child: OverflowBox(
        maxWidth: iw,
        maxHeight: ih,
        alignment: Alignment(e.imageOffsetX, e.imageOffsetY),
        child: photo,
      ),
    );
  }

  Widget _renderMockup(EditorElement e, double w, double h) {
    final quad = e.mockupQuad;
    final screen =
        e.mockupScreen ?? const Rect.fromLTRB(0.3423, 0.1519, 0.6572, 0.8477);
    final hasQuad = quad != null && quad.length == 4;
    final qSize = hasQuad ? mockupQuadSize(quad, w, h) : null;
    final left = hasQuad ? 0.0 : screen.left * w;
    final top = hasQuad ? 0.0 : screen.top * h;
    final sw = hasQuad ? qSize!.width : screen.width * w;
    final sh = hasQuad ? qSize!.height : screen.height * h;
    final hasPhoto = e.imagePath != null && e.imagePath!.isNotEmpty;
    final Widget photo;
    if (hasPhoto) {
      photo = ElementImage(
        path: e.imagePath,
        fit: BoxFit.cover,
        cacheWidth: _decodeWidth(sw),
      );
    } else if (widget.exporting) {
      photo = const ColoredBox(color: Color(0xFFE5E7EB));
    } else {
      photo = Container(
        color: const Color(0xFFE5E7EB),
        alignment: Alignment.center,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(
              TablerIcons.plus,
              size: (sw * 0.16).clamp(16.0, 40.0),
              color: const Color(0xFF475569),
            ),
            const SizedBox(height: 4),
            Text(
              'Add photo',
              style: TextStyle(
                fontSize: (sw * 0.09).clamp(10.0, 15.0),
                fontWeight: FontWeight.w600,
                color: const Color(0xFF475569),
              ),
            ),
          ],
        ),
      );
    }
    final matrix = hasQuad ? mockupQuadMatrix(quad, w, h, sw, sh) : null;
    final Widget screenLayer = matrix != null
        ? Positioned(
            left: 0,
            top: 0,
            width: sw,
            height: sh,
            child: Transform(
              alignment: Alignment.topLeft,
              transform: matrix,
              child: photo,
            ),
          )
        : Positioned(
            left: left,
            top: top,
            width: sw,
            height: sh,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(sw * 0.1),
              child: photo,
            ),
          );
    return SizedBox(
      width: w,
      height: h,
      child: Stack(
        clipBehavior: Clip.none,
        children: [
          screenLayer,
          Positioned.fill(
            child: IgnorePointer(
              child: Image.asset(
                e.mockupAsset!,
                fit: BoxFit.fill,
                width: w,
                height: h,
                cacheWidth: _decodeWidth(w),
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _cropBadge(EditorElement e) {
    return Positioned(
      left: 0,
      right: 0,
      top: ElementViewState._pad + e.height * widget.scale + 6,
      child: IgnorePointer(
        child: Center(
          child: Transform.rotate(
            angle: -e.rotation,
            child: Container(
              padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
              decoration: BoxDecoration(
                color: Colors.black.withValues(alpha: 0.78),
                borderRadius: BorderRadius.circular(6),
              ),
              child: const Text(
                'Crop · drag to move · pinch to zoom',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 11,
                  fontWeight: FontWeight.w600,
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _buildTextEditor(EditorElement e, double w, double h) {
    const canvaBlue = Color(0xFF2563EB);
    return SizedBox(
      width: w,
      height: h,
      child: TextSelectionTheme(
        data: TextSelectionThemeData(
          cursorColor: canvaBlue,
          selectionColor: canvaBlue.withValues(alpha: 0.34),
          selectionHandleColor: canvaBlue,
        ),
        child: TextField(
          groupId: 'canvas-inline-text-edit',
          controller: _textController,
          focusNode: _focusNode,
          expands: true,
          maxLines: null,
          textAlign: switch (e.textAlign) {
            'left' => TextAlign.left,
            'right' => TextAlign.right,
            'justify' => TextAlign.justify,
            _ => TextAlign.center,
          },
          textAlignVertical: switch (e.textVerticalAlign) {
            'top' => TextAlignVertical.top,
            'bottom' => TextAlignVertical.bottom,
            _ => TextAlignVertical.center,
          },
          cursorColor: canvaBlue,
          onTapOutside: (_) => _focusNode?.unfocus(),
          style: buildElementTextStyle(e, widget.scale),
          decoration: const InputDecoration(
            isDense: true,
            filled: false,
            contentPadding: EdgeInsets.zero,
            border: InputBorder.none,
            enabledBorder: InputBorder.none,
            focusedBorder: InputBorder.none,
          ),
        ),
      ),
    );
  }

  Widget _renderGated(EditorElement e, double w, double h) {
    final child = _render(e, w, h);
    if (!e.isTimelineClip) return child;
    final predicate = widget.videoActivePredicate;
    final playhead = widget.videoPlayheadListenable;
    if (playhead == null || widget.exporting) return child;
    return ValueListenableBuilder<int>(
      valueListenable: playhead,
      child: child,
      builder: (context, ms, frame) {
        final active = predicate?.call(ms) ?? true;
        if (!active) {
          return Visibility(
            visible: false,
            maintainState: true,
            child: frame!,
          );
        }
        final progress = e.transitionProgressAt(ms);
        final content = progress == null
            ? frame!
            : _applyClipTransition(e.transition, progress, frame!);
        return Visibility(
          visible: true,
          maintainState: true,
          child: content,
        );
      },
    );
  }

  Widget _applyClipTransition(String type, double progress, Widget child) {
    final t = progress.clamp(0.0, 1.0);
    switch (type) {
      case 'dissolve':
        return Opacity(opacity: t, child: child);
      case 'slide':
        return FractionalTranslation(
          translation: Offset(1 - t, 0),
          child: child,
        );
      case 'circleWipe':
        return ClipPath(
          clipper: _CircleRevealClipper(t),
          child: child,
        );
      case 'colorWipe':
        return _ColorWipeTransition(progress: t, child: child);
      case 'lineWipe':
        return ClipPath(
          clipper: _LineWipeClipper(t),
          child: child,
        );
      case 'matchMove':
        return Opacity(
          opacity: t,
          child: Transform.scale(scale: 0.9 + 0.1 * t, child: child),
        );
      case 'flow':
        return Opacity(
          opacity: t,
          child: FractionalTranslation(
            translation: Offset((1 - t) * 0.7, 0),
            child: child,
          ),
        );
      case 'stack':
        return FractionalTranslation(
          translation: Offset(0, 1 - t),
          child: child,
        );
      case 'chop':
        return FractionalTranslation(
          translation: Offset(-(1 - t) * 0.4, 0),
          child: Transform.scale(scale: 0.96 + 0.04 * t, child: child),
        );
      default:
        return child;
    }
  }

  Widget _render(EditorElement e, double w, double h) {
    switch (e.type) {
      case ElementType.text:
        final align = switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          'justify' => TextAlign.justify,
          _ => TextAlign.center,
        };
        final boxAlign = Alignment(
          switch (e.textAlign) {
            'left' || 'justify' => -1.0,
            'right' => 1.0,
            _ => 0.0,
          },
          switch (e.textVerticalAlign) {
            'top' => -1.0,
            'bottom' => 1.0,
            _ => 0.0,
          },
        );
        final displayText = displayElementText(e);
        final textStyle = buildElementTextStyle(e, widget.scale);
        final rawText = e.textCurve.abs() >= 1.0
            ? SizedBox(
                width: w,
                height: h,
                child: CustomPaint(
                  painter: CurvedTextPainter(
                    text: displayText,
                    style: textStyle,
                    curve: e.textCurve,
                  ),
                ),
              )
            : Text(
                displayText,
                textAlign: align,
                style: textStyle,
              );
        final scriptShiftY = switch (e.textScript) {
          'super' => -e.fontSize * 0.28 * widget.scale,
          'sub' => e.fontSize * 0.22 * widget.scale,
          _ => 0.0,
        };
        final Widget text = scriptShiftY == 0.0
            ? rawText
            : Transform.translate(offset: Offset(0, scriptShiftY), child: rawText);
        return Container(
          width: w,
          height: h,
          alignment: boxAlign,
          // Gradient text: mask the glyphs with the element's gradient.
          child: e.gradientEndColor == null
              ? text
              : ShaderMask(
                  blendMode: BlendMode.srcIn,
                  shaderCallback: (bounds) => buildElementGradient(
                    e.color,
                    e.gradientEndColor!,
                    e.gradientStyle,
                    bounds,
                  ),
                  child: text,
                ),
        );
      case ElementType.shape:
        final painted = CustomPaint(
          size: Size(w, h),
          painter: EditorShapePainter(e, widget.scale),
        );
        final shown = !e.flipX && !e.flipY
            ? painted
            : Transform.scale(
                scaleX: e.flipX ? -1.0 : 1.0,
                scaleY: e.flipY ? -1.0 : 1.0,
                child: painted,
              );
        return applyElementShadow(shown, e, widget.scale);
      case ElementType.image:
        if (e.mockupAsset != null) return _renderMockup(e, w, h);
        final frame = e.frameId != null ? findFrameDefinition(e.frameId!) : null;
        if (frame != null) {
          final hasPhoto = e.imagePath != null && e.imagePath!.isNotEmpty;
          final frameChild = hasPhoto
              ? _imageContent(e, w, h)
              : const SizedBox.expand(
                  child: CustomPaint(painter: CanvaPlaceholderPainter()),
                );
          return applyElementShadow(
            SizedBox(
              width: w,
              height: h,
              child: FrameGraphic(frame: frame, child: frameChild),
            ),
            e,
            widget.scale,
          );
        }
        final isCircle = e.shape == ShapeType.circle;
        final scaledStroke = e.strokeWidth * widget.scale;
        final content = e.imagePath == null
            ? (e.gridId != null
                  ? SizedBox(
                      width: w,
                      height: h,
                      child: const CustomPaint(
                        painter: CanvaPlaceholderPainter(),
                      ),
                    )
                  : Container(
                      width: w,
                      height: h,
                      color: e.color,
                      alignment: (!isCircle && h > w * 0.9)
                          ? const Alignment(0, -0.58)
                          : Alignment.center,
                      child: Column(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            TablerIcons.photo,
                            size: (math.min(w, h) * (isCircle ? 0.28 : 0.14))
                                .clamp(16.0, 44.0),
                            color: const Color(0xFF171513)
                                .withValues(alpha: .55),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            e.text.isEmpty ? 'Add photo' : e.text,
                            style: TextStyle(
                              fontSize:
                                  (math.min(w, h) * (isCircle ? 0.1 : 0.042))
                                      .clamp(9.0, 14.0),
                              fontWeight: FontWeight.w600,
                              color: const Color(0xFF171513)
                                  .withValues(alpha: .65),
                            ),
                          ),
                        ],
                      ),
                    ))
            : _imageContent(e, w, h);
        final clipped = applyElementImageEffects(
          SizedBox(width: w, height: h, child: content),
          e,
          widget.scale,
          isCircle: isCircle,
          applyCrop: !widget.cropping,
        );
        if (scaledStroke <= 0 ||
            e.strokeColor == null ||
            e.strokeStyle == StrokeStyle.none) {
          return applyElementShadow(clipped, e, widget.scale);
        }
        return Stack(
          children: [
            applyElementShadow(clipped, e, widget.scale),
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
                    borderRadius: !isCircle && e.borderRadius > 0.1
                        ? BorderRadius.circular(e.borderRadius * widget.scale)
                        : null,
                    border: Border.all(
                      color: e.strokeColor!,
                      width: scaledStroke,
                    ),
                  ),
                ),
              ),
            ),
          ],
        );
      case ElementType.chart:
        return SizedBox(
          width: w,
          height: h,
          child: CustomPaint(
            painter: ChartPainter(
              chartType: e.chartType,
              data: e.chartData ?? defaultChartData,
              showLabels: e.chartShowLabels,
              showValues: e.chartShowValues,
              textColor: e.color,
              scale: widget.scale,
            ),
          ),
        );
      case ElementType.table:
        return SizedBox(
          width: w,
          height: h,
          child: CustomPaint(
            painter: TablePainter(
              rows: e.tableRows,
              cols: e.tableCols,
              headerRow: e.tableHeaderRow,
              cells: e.tableCells,
              headerColor: e.tableHeaderColor ?? const Color(0xFFE2E8F0),
              cellColor: e.tableCellColor ?? const Color(0xFFFFFFFF),
              borderColor: e.strokeColor ?? const Color(0xFF334155),
              textColor: e.color,
              borderWidth: e.strokeWidth > 0 ? e.strokeWidth : 2.0,
              scale: widget.scale,
            ),
          ),
        );
      case ElementType.video:
        return SizedBox(
          width: w,
          height: h,
          child: VideoElementView(
            element: e,
            playing: widget.videoPlaying,
            playheadMs: widget.videoPlayheadMs,
            playingListenable: widget.videoPlayingListenable,
            playheadListenable: widget.videoPlayheadListenable,
            isActive: widget.videoActivePredicate,
            onMetadataReady: widget.onVideoMetadata,
            exporting: widget.exporting,
          ),
        );
    }
  }
}

class _CircleRevealClipper extends CustomClipper<Path> {
  const _CircleRevealClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final center = Offset(size.width / 2, size.height / 2);
    final maxRadius = math.sqrt(
      (size.width / 2) * (size.width / 2) +
          (size.height / 2) * (size.height / 2),
    );
    return Path()
      ..addOval(Rect.fromCircle(center: center, radius: maxRadius * progress));
  }

  @override
  bool shouldReclip(_CircleRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _LineWipeClipper extends CustomClipper<Path> {
  const _LineWipeClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) {
    final half = size.width / 2;
    final reveal = half * progress;
    return Path()
      ..addRect(Rect.fromLTRB(half - reveal, 0, half + reveal, size.height));
  }

  @override
  bool shouldReclip(_LineWipeClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _LeftRevealClipper extends CustomClipper<Path> {
  const _LeftRevealClipper(this.progress);

  final double progress;

  @override
  Path getClip(Size size) => Path()
    ..addRect(Rect.fromLTWH(0, 0, size.width * progress, size.height));

  @override
  bool shouldReclip(_LeftRevealClipper oldClipper) =>
      oldClipper.progress != progress;
}

class _ColorWipeTransition extends StatelessWidget {
  const _ColorWipeTransition({required this.progress, required this.child});

  final double progress;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    return LayoutBuilder(
      builder: (context, constraints) {
        final width = constraints.maxWidth;
        final reveal = width * progress;
        return Stack(
          fit: StackFit.expand,
          children: [
            ClipPath(
              clipper: _LeftRevealClipper(progress),
              child: child,
            ),
            if (progress < 1)
              Positioned(
                left: math.max(0, reveal - 12),
                top: 0,
                bottom: 0,
                width: 12,
                child: IgnorePointer(
                  child: ColoredBox(
                    color: Theme.of(context).colorScheme.primary,
                  ),
                ),
              ),
          ],
        );
      },
    );
  }
}
