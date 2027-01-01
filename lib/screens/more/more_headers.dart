part of '../more_screen.dart';

/// Scroll-morphing pinned header for the main More tab.
class _MoreHeaderDelegate extends SliverPersistentHeaderDelegate {
  _MoreHeaderDelegate({
    required this.theme,
    required this.scrollController,
    this.topInset = 0,
  });

  final ThemeData theme;
  final ScrollController scrollController;
  final double topInset;

  static const double _baseMinExtent = 54.0;

  @override
  double get maxExtent => 60.0 + topInset;

  @override
  double get minExtent => _baseMinExtent + topInset;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    return RepaintBoundary(
      child: ClipRect(
        child: AnimatedBuilder(
          animation: scrollController,
          builder: (context, _) {
            final offset = scrollController.hasClients
                ? scrollController.offset
                : 0.0;
            final raw = ((offset - 8.0) / 56.0).clamp(0.0, 1.0);
            final ease = Curves.easeOutCubic.transform(raw);
            final barAlpha = Curves.easeInOutCubic.transform(raw);

            final titleScale = lerpDouble(1.0, 0.74, ease)!;
            final titleTop = topInset + lerpDouble(8.0, 0.0, ease)!;
            final titleHeight = lerpDouble(46.0, _baseMinExtent, ease)!;

            return DecoratedBox(
              decoration: BoxDecoration(
                color: theme.colorScheme.surface.withValues(alpha: barAlpha),
                border: Border(
                  bottom: BorderSide(
                    color: theme.colorScheme.outlineVariant.withValues(
                      alpha: barAlpha,
                    ),
                  ),
                ),
                boxShadow: [
                  BoxShadow(
                    color: Colors.black.withValues(alpha: 0.045 * barAlpha),
                    blurRadius: 10,
                    offset: const Offset(0, 2),
                  ),
                ],
              ),
              child: Stack(
                fit: StackFit.expand,
                children: [
                  Positioned(
                    left: 20,
                    right: 20,
                    top: titleTop,
                    height: titleHeight,
                    child: Align(
                      alignment: Alignment.centerLeft,
                      child: Transform.scale(
                        scale: titleScale,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          'More',
                          maxLines: 1,
                          softWrap: false,
                          style: theme.textTheme.headlineMedium,
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            );
          },
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _MoreHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.scrollController != scrollController ||
        oldDelegate.topInset != topInset;
  }
}

/// Shared large-title -> compact pinned header for More push pages, matching
/// Templates and Library (with optional tucking search bar, zero saveLayer).
class _SubPageHeaderDelegate extends SliverPersistentHeaderDelegate {
  _SubPageHeaderDelegate({
    required this.theme,
    required this.title,
    required this.onBack,
    this.trailingAction,
    this.searchController,
    this.searchFocus,
    this.searchHint,
    this.query = '',
    this.onQueryChanged,
    this.onClear,
    this.onSearchTap,
    this.topInset = 0,
  });

  final ThemeData theme;
  final String title;
  final VoidCallback onBack;
  final Widget? trailingAction;
  final TextEditingController? searchController;
  final FocusNode? searchFocus;
  final String? searchHint;
  final String query;
  final ValueChanged<String>? onQueryChanged;
  final VoidCallback? onClear;
  final VoidCallback? onSearchTap;
  final double topInset;

  static const double _baseMinExtent = 54.0;

  bool get _hasSearch => searchController != null;

  @override
  double get maxExtent => (_hasSearch ? 158.0 : 98.0) + topInset;

  @override
  double get minExtent => _baseMinExtent + topInset;

  @override
  Widget build(
    BuildContext context,
    double shrinkOffset,
    bool overlapsContent,
  ) {
    final t = (shrinkOffset / (maxExtent - minExtent)).clamp(0.0, 1.0);
    final ease = Curves.easeOutCubic.transform(t);
    final barAlpha = Curves.easeInOutCubic.transform(
      ((t - 0.12) / 0.72).clamp(0.0, 1.0),
    );

    final titleLeft = lerpDouble(20.0, 52.0, ease)!;
    final titleTop = topInset + lerpDouble(50.0, 0.0, ease)!;
    final titleHeight = lerpDouble(38.0, _baseMinExtent, ease)!;
    final titleScale = lerpDouble(1.0, 0.72, ease)!;

    final searchLinear = (1.0 - (t / 0.55)).clamp(0.0, 1.0);
    final searchAlpha = Curves.easeOut.transform(searchLinear);
    final searchScale = lerpDouble(0.95, 1.0, searchAlpha)!;
    final searchTop = topInset + lerpDouble(98.0, 74.0, t)!;

    final iconLinear = ((t - 0.35) / 0.65).clamp(0.0, 1.0);
    final iconAlpha = Curves.easeOutCubic.transform(iconLinear);
    final iconScale = 0.72 + 0.28 * Curves.easeOutBack.transform(iconLinear);

    return RepaintBoundary(
      child: ClipRect(
        child: DecoratedBox(
          decoration: BoxDecoration(
            color: theme.colorScheme.surface.withValues(alpha: barAlpha),
            border: Border(
              bottom: BorderSide(
                color: theme.colorScheme.outlineVariant.withValues(
                  alpha: barAlpha,
                ),
              ),
            ),
            boxShadow: [
              BoxShadow(
                color: Colors.black.withValues(alpha: 0.045 * barAlpha),
                blurRadius: 10,
                offset: const Offset(0, 2),
              ),
            ],
          ),
          child: Stack(
            fit: StackFit.expand,
            clipBehavior: Clip.hardEdge,
            children: [
              if (_hasSearch)
                Positioned(
                  left: 20,
                  right: 20,
                  top: searchTop,
                  height: 48,
                  child: IgnorePointer(
                    ignoring: t > 0.45,
                    child: ExcludeSemantics(
                      excluding: t > 0.45,
                      child: Transform.scale(
                        scale: searchScale,
                        alignment: Alignment.topCenter,
                        child: Container(
                          padding: const EdgeInsets.symmetric(
                            horizontal: 14,
                            vertical: 2,
                          ),
                          decoration: BoxDecoration(
                            color: theme.colorScheme.surfaceContainerHighest
                                .withValues(alpha: searchAlpha),
                            borderRadius: BorderRadius.circular(18),
                            border: Border.all(
                              color: theme.colorScheme.outlineVariant
                                  .withValues(alpha: searchAlpha),
                            ),
                            boxShadow: [
                              BoxShadow(
                                color: Colors.black.withValues(
                                  alpha: 0.04 * searchAlpha,
                                ),
                                blurRadius: 10,
                                offset: const Offset(0, 3),
                              ),
                            ],
                          ),
                          child: Row(
                            children: [
                              Icon(
                                TablerIcons.search,
                                size: 19,
                                color: theme.colorScheme.onSurfaceVariant
                                    .withValues(alpha: searchAlpha),
                              ),
                              const SizedBox(width: 8),
                              Expanded(
                                child: TextField(
                                  controller: searchController,
                                  focusNode: searchFocus,
                                  onChanged: onQueryChanged,
                                  onTapOutside: (_) =>
                                      FocusScope.of(context).unfocus(),
                                  style: theme.textTheme.bodyMedium?.copyWith(
                                    color: theme.colorScheme.onSurface
                                        .withValues(alpha: searchAlpha),
                                  ),
                                  decoration: InputDecoration(
                                    hintText: searchHint ?? 'Search',
                                    hintStyle: theme.textTheme.bodyMedium
                                        ?.copyWith(
                                          color: theme
                                              .colorScheme
                                              .onSurfaceVariant
                                              .withValues(alpha: searchAlpha),
                                        ),
                                    filled: false,
                                    isDense: true,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: const EdgeInsets.symmetric(
                                      vertical: 12,
                                    ),
                                  ),
                                ),
                              ),
                              if (query.isNotEmpty)
                                GestureDetector(
                                  onTap: onClear,
                                  child: Padding(
                                    padding: const EdgeInsets.all(4),
                                    child: Icon(
                                      TablerIcons.x,
                                      size: 18,
                                      color: theme.colorScheme.onSurfaceVariant
                                          .withValues(alpha: searchAlpha),
                                    ),
                                  ),
                                ),
                            ],
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              // Always-accessible back button.
              Positioned(
                left: 4,
                top: topInset + 3,
                width: 48,
                height: 48,
                child: IconButton(
                  tooltip: 'Back',
                  onPressed: onBack,
                  icon: Icon(
                    TablerIcons.chevronLeft,
                    color: theme.colorScheme.onSurface,
                  ),
                ),
              ),
              // Single morphing title.
              Positioned(
                left: titleLeft,
                right: _hasSearch ? 128 : 96,
                top: titleTop,
                height: titleHeight,
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Transform.scale(
                    scale: titleScale,
                    alignment: Alignment.centerLeft,
                    child: Text(
                      title,
                      maxLines: 1,
                      softWrap: false,
                      style: theme.textTheme.headlineMedium,
                    ),
                  ),
                ),
              ),
              // Optional trailing actions (search icon + Import / Clear / Empty).
              Positioned(
                right: 8,
                top: topInset + 3,
                height: 48,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (_hasSearch)
                      IgnorePointer(
                        ignoring: t < 0.5,
                        child: ExcludeSemantics(
                          excluding: t < 0.5,
                          child: Transform.translate(
                            offset: Offset(10.0 * (1.0 - iconAlpha), 0),
                            child: Transform.scale(
                              scale: iconScale,
                              child: IconButton(
                                tooltip: searchHint ?? 'Search',
                                onPressed: onSearchTap,
                                icon: Icon(
                                  TablerIcons.search,
                                  size: 20,
                                  color: theme.colorScheme.onSurface.withValues(
                                    alpha: iconAlpha,
                                  ),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                    ?trailingAction,
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  @override
  bool shouldRebuild(covariant _SubPageHeaderDelegate oldDelegate) {
    return oldDelegate.theme != theme ||
        oldDelegate.title != title ||
        oldDelegate.query != query ||
        oldDelegate.trailingAction != trailingAction ||
        oldDelegate.searchController != searchController ||
        oldDelegate.topInset != topInset;
  }
}

class _PressScale extends StatefulWidget {
  const _PressScale({required this.child});
  final Widget child;

  @override
  State<_PressScale> createState() => _PressScaleState();
}

class _PressScaleState extends State<_PressScale> {
  bool _pressed = false;

  void _setPressed(bool next) {
    if (_pressed != next) setState(() => _pressed = next);
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      onPointerDown: (_) => _setPressed(true),
      onPointerUp: (_) => _setPressed(false),
      onPointerCancel: (_) => _setPressed(false),
      child: AnimatedScale(
        scale: _pressed ? 0.96 : 1.0,
        duration: Duration(milliseconds: _pressed ? 90 : 180),
        curve: _pressed ? Curves.easeOutCubic : Curves.easeOutBack,
        child: widget.child,
      ),
    );
  }
}

class _SectionLabel extends StatelessWidget {
  const _SectionLabel(this.text);
  final String text;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 8),
      child: Text(
        text.toUpperCase(),
        style: theme.textTheme.labelSmall?.copyWith(
          letterSpacing: 1.1,
          fontSize: 10.5,
          fontWeight: FontWeight.w600,
          color: theme.colorScheme.onSurfaceVariant,
        ),
      ),
    );
  }
}

class _RowDivider extends StatelessWidget {
  const _RowDivider();

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(left: 40),
      child: Divider(
        height: 1,
        thickness: 0.7,
        color: theme.colorScheme.outlineVariant,
      ),
    );
  }
}

class _MenuRow extends StatelessWidget {
  const _MenuRow({
    required this.icon,
    required this.label,
    required this.onTap,
    this.subtitle,
    this.trailingText,
    this.trailing,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;
  final String? subtitle;
  final String? trailingText;
  final Widget? trailing;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    return Material(
      color: Colors.transparent,
      child: InkWell(
        onTap: onTap,
        highlightColor: ink.withValues(alpha: .045),
        splashColor: ink.withValues(alpha: .06),
        borderRadius: BorderRadius.circular(10),
        child: Padding(
          padding: EdgeInsets.symmetric(
            vertical: trailing != null ? 10 : 16,
            horizontal: 2,
          ),
          child: Row(
            children: [
              SizedBox(width: 24, child: Icon(icon, size: 21, color: ink)),
              const SizedBox(width: 16),
              Expanded(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      label,
                      style: theme.textTheme.bodyLarge?.copyWith(
                        color: ink,
                        fontWeight: FontWeight.w500,
                        letterSpacing: -0.1,
                      ),
                    ),
                    if (subtitle != null) ...[
                      const SizedBox(height: 2),
                      Text(
                        subtitle!,
                        style: theme.textTheme.bodySmall?.copyWith(
                          color: theme.colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
              if (trailing != null)
                trailing!
              else ...[
                if (trailingText != null) ...[
                  Text(
                    trailingText!,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                      fontWeight: FontWeight.w500,
                    ),
                  ),
                  const SizedBox(width: 8),
                ],
                Icon(
                  TablerIcons.chevronRight,
                  size: 14,
                  color: ink.withValues(alpha: .7),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

