import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/draft.dart';
import '../services/template_suggestions.dart';
import 'glass_surface.dart';
import 'template_preview.dart';

/// Shared fitted solid bottom sheet for draft actions on Home and Library.
void showDraftOptionsSheet(
  BuildContext context, {
  required Draft draft,
  ValueChanged<String>? onRename,
  VoidCallback? onDownload,
  VoidCallback? onDuplicate,
  VoidCallback? onSaveAsTemplate,
  VoidCallback? onShareTemplate,
  VoidCallback? onDelete,
}) {
  showAppSheet<void>(
    context: context,
    detents: const {GlassSheetDetent.fitted},
    surfaceStyle: GlassSurfaceStyle.solid,
    builder: (sheetContext) => _DraftOptionsSheetBody(
      sheetContext: sheetContext,
      draft: draft,
      onRename: onRename,
      onDownload: onDownload,
      onDuplicate: onDuplicate,
      onSaveAsTemplate: onSaveAsTemplate,
      onShareTemplate: onShareTemplate,
      onDelete: onDelete,
    ),
  );
}

class _DraftOptionsSheetBody extends StatefulWidget {
  const _DraftOptionsSheetBody({
    required this.sheetContext,
    required this.draft,
    this.onRename,
    this.onDownload,
    this.onDuplicate,
    this.onSaveAsTemplate,
    this.onShareTemplate,
    this.onDelete,
  });

  final BuildContext sheetContext;
  final Draft draft;
  final ValueChanged<String>? onRename;
  final VoidCallback? onDownload;
  final VoidCallback? onDuplicate;
  final VoidCallback? onSaveAsTemplate;
  final VoidCallback? onShareTemplate;
  final VoidCallback? onDelete;

  @override
  State<_DraftOptionsSheetBody> createState() => _DraftOptionsSheetBodyState();
}

class _DraftOptionsSheetBodyState extends State<_DraftOptionsSheetBody> {
  late String _title = widget.draft.title;
  bool _editing = false;
  TextEditingController? _ctrl;
  FocusNode? _focus;

  @override
  void dispose() {
    _ctrl?.dispose();
    _focus?.dispose();
    super.dispose();
  }

  void _startEditing() {
    if (widget.onRename == null || _editing) return;
    final ctrl = TextEditingController(text: _title)
      ..selection = TextSelection(baseOffset: 0, extentOffset: _title.length);
    final focus = FocusNode();
    _ctrl?.dispose();
    _focus?.dispose();
    setState(() {
      _ctrl = ctrl;
      _focus = focus;
      _editing = true;
    });
  }

  void _commitRename() {
    if (!_editing) return;
    final next = _ctrl?.text.trim() ?? '';
    final unchanged = next.isEmpty || next == _title;
    setState(() {
      if (!unchanged) _title = next;
      _editing = false;
    });
    if (!unchanged) {
      widget.onRename?.call(next);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final timeLabel = TemplateSuggestions.relativeTime(widget.draft.updatedAt);
    final keyboardInset = MediaQuery.viewInsetsOf(context).bottom;

    return Padding(
      padding: EdgeInsets.only(bottom: keyboardInset),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(8, 8, 8, 12),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(12, 8, 12, 12),
                child: Row(
                  children: [
                    Container(
                      width: 48,
                      height: 58,
                      decoration: BoxDecoration(
                        color: theme.colorScheme.surface,
                        borderRadius: BorderRadius.circular(10),
                        border: Border.all(
                          color: theme.colorScheme.outlineVariant,
                        ),
                      ),
                      child: DraftPreview(
                        draft: widget.draft,
                        borderRadius: BorderRadius.circular(9),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          if (_editing)
                            Theme(
                              data: theme.copyWith(
                                textSelectionTheme: TextSelectionThemeData(
                                  selectionColor: theme.colorScheme.onSurface
                                      .withValues(alpha: 0.16),
                                  cursorColor: theme.colorScheme.onSurface,
                                  selectionHandleColor:
                                      theme.colorScheme.onSurface,
                                ),
                              ),
                              child: Material(
                                type: MaterialType.transparency,
                                child: TextField(
                                  controller: _ctrl,
                                  focusNode: _focus,
                                  autofocus: true,
                                  cursorColor: theme.colorScheme.onSurface,
                                  textInputAction: TextInputAction.done,
                                  onSubmitted: (_) => _commitRename(),
                                  onTapOutside: (_) => _commitRename(),
                                  style: theme.textTheme.titleMedium,
                                  decoration: const InputDecoration(
                                    isCollapsed: true,
                                    filled: false,
                                    border: InputBorder.none,
                                    enabledBorder: InputBorder.none,
                                    focusedBorder: InputBorder.none,
                                    contentPadding: EdgeInsets.zero,
                                  ),
                                ),
                              ),
                            )
                          else
                            GestureDetector(
                              onTap: widget.onRename == null
                                  ? null
                                  : _startEditing,
                              behavior: HitTestBehavior.opaque,
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _title,
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium,
                                    ),
                                  ),
                                  if (widget.onRename != null) ...[
                                    const SizedBox(width: 6),
                                    Tooltip(
                                      message: 'Rename',
                                      child: Icon(
                                        TablerIcons.pencil,
                                        size: 15,
                                        color: theme
                                            .colorScheme
                                            .onSurfaceVariant,
                                      ),
                                    ),
                                  ],
                                ],
                              ),
                            ),
                          const SizedBox(height: 2),
                          Text(
                            '${widget.draft.sizeLabel} · $timeLabel',
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            style: theme.textTheme.bodySmall,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
              const GlassDivider(),
              if (widget.onDownload != null)
                GlassListTile(
                  leading: const Icon(TablerIcons.download),
                  title: const Text('Download'),
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onDownload!();
                  },
                ),
              if (widget.onDuplicate != null)
                GlassListTile(
                  leading: const Icon(TablerIcons.copy),
                  title: const Text('Make a copy'),
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onDuplicate!();
                  },
                ),
              if (widget.onSaveAsTemplate != null)
                GlassListTile(
                  leading: const Icon(TablerIcons.layoutBoard),
                  title: const Text('Save as template'),
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onSaveAsTemplate!();
                  },
                ),
              if (widget.onShareTemplate != null)
                GlassListTile(
                  leading: const Icon(TablerIcons.share),
                  title: const Text('Share as template'),
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onShareTemplate!();
                  },
                ),
              if (widget.onDelete != null) ...[
                const GlassDivider(),
                GlassListTile(
                  leading: Icon(
                    TablerIcons.trash,
                    color: theme.colorScheme.error,
                  ),
                  title: Text(
                    'Delete',
                    style: TextStyle(color: theme.colorScheme.error),
                  ),
                  onTap: () {
                    Navigator.of(widget.sheetContext).pop();
                    widget.onDelete!();
                  },
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}

/// Compact translucent circular overflow trigger for draft cards.
class DraftOptionsButton extends StatelessWidget {
  const DraftOptionsButton({super.key, required this.onTap});

  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    return Tooltip(
      message: 'Draft options',
      child: Material(
        color: Colors.black.withValues(alpha: .36),
        shape: const CircleBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          customBorder: const CircleBorder(),
          child: const SizedBox(
            width: 28,
            height: 28,
            child: Icon(
              TablerIcons.dots,
              size: 15,
              color: Colors.white,
            ),
          ),
        ),
      ),
    );
  }
}
