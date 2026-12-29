import 'package:flutter/material.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import '../models/draft.dart';
import '../services/template_suggestions.dart';
import 'template_preview.dart';

/// Pure-white modal dialog for renaming a document. Returns the trimmed new
/// title, or `null` if cancelled or unchanged.
Future<String?> showRenameDraftDialog(
  BuildContext context, {
  required String currentTitle,
}) {
  return showDialog<String>(
    context: context,
    builder: (dialogContext) => _RenameDraftDialog(currentTitle: currentTitle),
  );
}

class _RenameDraftDialog extends StatefulWidget {
  const _RenameDraftDialog({required this.currentTitle});

  final String currentTitle;

  @override
  State<_RenameDraftDialog> createState() => _RenameDraftDialogState();
}

class _RenameDraftDialogState extends State<_RenameDraftDialog> {
  late final TextEditingController _ctrl = TextEditingController(
    text: widget.currentTitle,
  )..selection = TextSelection(
      baseOffset: 0,
      extentOffset: widget.currentTitle.length,
    );

  @override
  void dispose() {
    _ctrl.dispose();
    super.dispose();
  }

  void _submit() {
    final next = _ctrl.text.trim();
    if (next.isEmpty) return;
    Navigator.of(context).pop(next == widget.currentTitle ? null : next);
  }

  @override
  Widget build(BuildContext context) {
    final scheme = Theme.of(context).colorScheme;
    final canSave = _ctrl.text.trim().isNotEmpty;
    return Dialog(
      backgroundColor: scheme.surfaceContainer,
      surfaceTintColor: Colors.transparent,
      insetPadding: const EdgeInsets.symmetric(horizontal: 24),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(24)),
      child: ConstrainedBox(
        constraints: const BoxConstraints(maxWidth: 380),
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 22, 24, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Text(
                'Rename design',
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 19,
                  fontWeight: FontWeight.w700,
                  letterSpacing: -0.3,
                ),
              ),
              const SizedBox(height: 16),
              TextField(
                controller: _ctrl,
                autofocus: true,
                textInputAction: TextInputAction.done,
                onChanged: (_) => setState(() {}),
                onSubmitted: (_) => _submit(),
                style: TextStyle(
                  color: scheme.onSurface,
                  fontSize: 15.5,
                  fontWeight: FontWeight.w500,
                ),
                decoration: InputDecoration(
                  hintText: 'Document name',
                  filled: true,
                  fillColor: scheme.surfaceContainerHighest,
                  contentPadding: const EdgeInsets.symmetric(
                    horizontal: 14,
                    vertical: 14,
                  ),
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide.none,
                  ),
                  focusedBorder: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(14),
                    borderSide: BorderSide(
                      color: scheme.onSurface,
                      width: 1.4,
                    ),
                  ),
                ),
              ),
              const SizedBox(height: 18),
              Row(
                mainAxisAlignment: MainAxisAlignment.end,
                children: [
                  TextButton(
                    onPressed: () => Navigator.of(context).pop(),
                    style: TextButton.styleFrom(
                      foregroundColor: scheme.onSurfaceVariant,
                    ),
                    child: const Text('Cancel'),
                  ),
                  const SizedBox(width: 8),
                  FilledButton(
                    onPressed: canSave ? _submit : null,
                    style: FilledButton.styleFrom(
                      backgroundColor: scheme.onSurface,
                      foregroundColor: scheme.surface,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(12),
                      ),
                    ),
                    child: const Text('Save'),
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
  GlassModalSheet.show<void>(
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
