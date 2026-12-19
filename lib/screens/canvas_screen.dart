import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/services.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import '../services/canvas_exporter.dart';
import '../services/draft_store.dart';
import '../services/font_store.dart';
import '../widgets/glass_surface.dart';
import '../widgets/template_preview.dart';

enum _Tool {
  templates,
  elements,
  text,
  cameraRoll,
  uploads,
  background,
  layers,
}

/// What undo/redo restores: elements plus the canvas background.
class _EditorSnapshot {
  _EditorSnapshot(this.elements, this.background);

  final List<EditorElement> elements;
  final Color background;
}

class CanvasScreen extends StatefulWidget {
  const CanvasScreen({super.key, required this.draft});

  final Draft draft;

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> {
  late Draft _draft;
  String? _selectedId;
  final List<_EditorSnapshot> _undo = [];
  final List<_EditorSnapshot> _redo = [];
  bool _gestureOpen = false;
  bool _gestureDirty = false;
  Color _background = const Color(0xFFFFFFFF);
  final ImagePicker _picker = ImagePicker();
  _Tool? _activeTool;
  List<File> _uploads = const [];
  int _idCounter = 0;
  final GlobalKey _canvasKey = GlobalKey();
  final TransformationController _zoom = TransformationController();
  bool _exportTransparent = false;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _background = _draft.backgroundColor;
    _loadUploads();
  }

  @override
  void dispose() {
    // Safety net: persist a gesture that was interrupted by leaving.
    if (_gestureOpen && _gestureDirty) _save();
    _zoom.dispose();
    super.dispose();
  }

  List<EditorElement> get _elements => _draft.elements;
  EditorElement? get _selected {
    if (_selectedId == null) return null;
    for (final e in _elements) {
      if (e.id == _selectedId) return e;
    }
    return null;
  }

  _EditorSnapshot _snapshot() =>
      _EditorSnapshot(_elements.map((e) => e.copy()).toList(), _background);

  void _pushHistory() {
    _undo.add(_snapshot());
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  Future<void> _saveQueue = Future<void>.value();

  /// Persists the current draft. Writes are queued so a fast gesture-end save
  /// can never be overwritten by an earlier, slower one.
  void _save() {
    final now = DateTime.now();
    final snapshot = _draft.copyWith(
      updatedAt: now,
      elements: _elements.map((e) => e.copy()).toList(),
      backgroundColor: _background,
    );
    _draft = _draft.copyWith(updatedAt: now, backgroundColor: _background);
    _saveQueue = _saveQueue
        .then((_) => DraftStore.upsert(snapshot))
        .catchError((Object _) {});
  }

  void _mutate(void Function() fn, {bool history = true, bool persist = true}) {
    if (history) _pushHistory();
    setState(fn);
    if (persist) _save();
  }

  /// Starts a continuous interaction (drag, resize, rotate, slider). History
  /// is captured here because the element is mutated before the callback.
  void _startGesture() {
    if (_gestureOpen) return;
    _gestureOpen = true;
    _gestureDirty = false;
    _pushHistory();
  }

  /// Updates during a gesture: no history entry and no disk write per frame.
  void _updateGesture(void Function() fn) {
    if (!_gestureOpen) _startGesture();
    _gestureDirty = true;
    setState(fn);
  }

  /// Ends a gesture: persist once if anything changed.
  void _endGesture() {
    if (_gestureOpen) {
      if (_gestureDirty) {
        _save();
      } else if (_undo.isNotEmpty) {
        _undo.removeLast(); // no-op gesture: don't leave a dead undo step
      }
    }
    _gestureOpen = false;
    _gestureDirty = false;
  }

  void _restore(_EditorSnapshot snapshot) {
    setState(() {
      _draft = _draft.copyWith(
        elements: snapshot.elements.map((e) => e.copy()).toList(),
      );
      _background = snapshot.background;
      if (_selectedId != null &&
          !_draft.elements.any((e) => e.id == _selectedId)) {
        _selectedId = null;
      }
    });
    _save();
  }

  void _undoAction() {
    if (_undo.isEmpty) return;
    _redo.add(_snapshot());
    _restore(_undo.removeLast());
  }

  void _redoAction() {
    if (_redo.isEmpty) return;
    _undo.add(_snapshot());
    _restore(_redo.removeLast());
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  void _addElement(EditorElement el) {
    _mutate(() {
      el.zIndex = _elements.isEmpty
          ? 0
          : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      _draft = _draft.copyWith(elements: [..._elements, el]);
      _selectedId = el.id;
    });
  }

  void _addText() {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.25,
        y: h * 0.4,
        width: w * 0.5,
        height: 80,
        text: 'Double-tap to edit',
      ),
    );
  }

  void _addShape(ShapeType shape) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.shape,
        x: w * 0.3,
        y: h * 0.3,
        width: w * 0.4,
        height: h * 0.25,
        shape: shape,
        color: const Color(0xFFD62828),
      ),
    );
  }

  Future<Directory> _uploadsDir() async {
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/uploads');
    await folder.create(recursive: true);
    return folder;
  }

  Future<void> _loadUploads() async {
    try {
      final folder = await _uploadsDir();
      final files =
          folder
              .listSync()
              .whereType<File>()
              .where((f) => !f.path.endsWith('.tmp'))
              .toList()
            ..sort((a, b) => b.path.compareTo(a.path));
      if (!mounted) return;
      setState(() => _uploads = files);
    } catch (_) {
      // Uploads are best-effort outside a real device (e.g. widget tests).
    }
  }

  Future<String?> _pickAndStoreImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return null;
    final folder = await _uploadsDir();
    final ext = picked.path.split('.').last.toLowerCase();
    final dest = File(
      '${folder.path}/${_newId()}.${ext.isEmpty ? 'png' : ext}',
    );
    await File(picked.path).copy(dest.path);
    await _loadUploads();
    return dest.path;
  }

  Future<void> _addImage(ImageSource source) async {
    final path = await _pickAndStoreImage(source);
    if (path != null) _addImagePath(path);
  }

  Future<void> _replaceImage(EditorElement el) async {
    final source = await showModalBottomSheet<ImageSource>(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.camera),
              title: const Text('Take photo'),
              onTap: () => Navigator.pop(context, ImageSource.camera),
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.images),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, ImageSource.gallery),
            ),
          ],
        ),
      ),
    );
    if (source == null) return;
    final path = await _pickAndStoreImage(source);
    if (path == null) return;
    el.imagePath = path;
    _updateElement(el);
  }

  void _addImagePath(String path) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.image,
        x: w * 0.2,
        y: h * 0.2,
        width: w * 0.6,
        height: h * 0.4,
        imagePath: path,
      ),
    );
  }

  void _applyTemplate(TemplateItem template) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final built =
        template.buildElements?.call(w, h, _newId) ?? <EditorElement>[];
    for (int i = 0; i < built.length; i++) {
      built[i].zIndex = i;
    }
    _mutate(() {
      _draft = _draft.copyWith(
        elements: built,
        backgroundColor: template.backgroundColor,
      );
      _background = template.backgroundColor;
      _selectedId = null;
    });
  }

  void _addEmoji(String emoji) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(
      EditorElement(
        id: _newId(),
        type: ElementType.text,
        x: w * 0.35,
        y: h * 0.35,
        width: w * 0.3,
        height: w * 0.3,
        text: emoji,
        fontSize: w * 0.2,
        color: Colors.black,
      ),
    );
  }

  void _deleteSelected() {
    if (_selectedId == null) return;
    _mutate(() {
      _draft = _draft.copyWith(
        elements: _elements.where((e) => e.id != _selectedId).toList(),
      );
      _selectedId = null;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(
        content: const Text('Element deleted'),
        action: SnackBarAction(label: 'Undo', onPressed: _undoAction),
      ),
    );
  }

  void _duplicateElement(EditorElement sel) {
    final copy = sel.copy(id: _newId())
      ..x += 20
      ..y += 20;
    _addElement(copy);
  }

  void _duplicateSelected() {
    final sel = _selected;
    if (sel == null) return;
    _duplicateElement(sel);
  }

  void _bringFront() {
    final sel = _selected;
    if (sel == null) return;
    _mutate(() {
      final maxZ = _elements.map((e) => e.zIndex).reduce(math.max);
      sel.zIndex = maxZ + 1;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  void _sendBack() {
    final sel = _selected;
    if (sel == null) return;
    _mutate(() {
      final minZ = _elements.map((e) => e.zIndex).reduce(math.min);
      sel.zIndex = minZ - 1;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  Future<void> _pickColor(EditorElement el) async {
    final colors = <Color>[
      Colors.black,
      Colors.white,
      const Color(0xFF6C3CE9),
      Colors.red,
      Colors.orange,
      Colors.yellow,
      Colors.green,
      Colors.blue,
      Colors.pink,
      Colors.brown,
      Colors.grey,
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors
              .map(
                (c) => GestureDetector(
                  onTap: () => Navigator.pop(context, c),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (picked != null) {
      el.color = picked;
      _updateElement(el);
    }
  }

  Future<void> _pickFont(EditorElement el) async {
    await FontStore.loadAll();
    if (!mounted) return;
    final picked = await showModalBottomSheet<String?>(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) {
          final customFonts = FontStore.fonts;
          return SafeArea(
            child: ConstrainedBox(
              constraints: BoxConstraints(
                maxHeight: MediaQuery.of(context).size.height * 0.75,
              ),
              child: ListView(
                shrinkWrap: true,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 8),
                    child: Row(
                      children: [
                        Expanded(
                          child: Text(
                            'Font',
                            style: Theme.of(context).textTheme.titleLarge,
                          ),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            try {
                              final imported =
                                  await FontStore.importFromPicker();
                              if (imported == null || !context.mounted) return;
                              Navigator.pop(context, imported.family);
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(
                                  content: Text('Could not import font: $e'),
                                ),
                              );
                            }
                          },
                          icon: const Icon(
                            PhosphorIconsRegular.uploadSimple,
                            size: 16,
                          ),
                          label: const Text('Import .ttf'),
                        ),
                      ],
                    ),
                  ),
                  Padding(
                    padding: const EdgeInsets.fromLTRB(16, 0, 16, 8),
                    child: Text(
                      'Have a custom font like Preeti? Import its .ttf or .otf file from your phone.',
                      style: Theme.of(context).textTheme.bodySmall?.copyWith(
                        color: Theme.of(context).colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                  if (customFonts.isNotEmpty) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(16, 8, 16, 4),
                      child: Text(
                        'Imported',
                        style: Theme.of(context).textTheme.labelMedium
                            ?.copyWith(
                              color: Theme.of(context)
                                  .colorScheme
                                  .onSurfaceVariant,
                            ),
                      ),
                    ),
                    for (final font in customFonts)
                      ListTile(
                        title: Text(
                          font.label,
                          style: TextStyle(fontFamily: font.family),
                        ),
                        subtitle: Text(
                          'नमस्ते · SajiloDesign',
                          style: TextStyle(
                            fontFamily: font.family,
                            fontSize: 16,
                          ),
                        ),
                        selected: el.fontFamily == font.family,
                        trailing: IconButton(
                          icon: const Icon(
                            PhosphorIconsRegular.trash,
                            size: 18,
                          ),
                          tooltip: 'Remove font',
                          onPressed: () async {
                            await FontStore.remove(font);
                            if (el.fontFamily == font.family) {
                              el.fontFamily = null;
                              _updateElement(el);
                            }
                            setModal(() {});
                          },
                        ),
                        onTap: () => Navigator.pop(context, font.family),
                      ),
                    const Divider(),
                  ],
                  for (final font in editorFonts)
                    ListTile(
                      title: Text(
                        font.label,
                        style: TextStyle(
                          fontFamily: font.family,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 500)]
                              : null,
                        ),
                      ),
                      subtitle: Text(
                        'नमस्ते · SajiloDesign',
                        style: TextStyle(
                          fontFamily: font.family,
                          fontSize: 16,
                          fontVariations: font.variableWeight
                              ? const [FontVariation('wght', 400)]
                              : null,
                        ),
                      ),
                      selected: el.fontFamily == font.family,
                      trailing: el.fontFamily == font.family
                          ? Icon(
                              PhosphorIconsRegular.caretRight,
                              size: 16,
                              color: Theme.of(context).colorScheme.primary,
                            )
                          : null,
                      onTap: () => Navigator.pop(context, font.family ?? ''),
                    ),
                ],
              ),
            ),
          );
        },
      ),
    );
    if (picked != null) {
      el.fontFamily = picked.isEmpty ? null : picked;
      _updateElement(el);
    }
  }

  void _updateElement(EditorElement el) {
    _mutate(() {
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  /// Same as [_updateElement] but coalesced into the active gesture.
  void _updateElementLive(EditorElement el) {
    _updateGesture(() {
      final idx = _elements.indexWhere((e) => e.id == el.id);
      if (idx >= 0) _elements[idx] = el;
      _draft = _draft.copyWith(elements: [..._elements]);
    });
  }

  Future<void> _pickBackground() async {
    final colors = <Color>[
      Colors.white,
      Colors.black,
      const Color(0xFFF5F5F5),
      const Color(0xFFFFF3E0),
      const Color(0xFFE8F5E9),
      const Color(0xFFE3F2FD),
      const Color(0xFFFCE4EC),
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors
              .map(
                (c) => GestureDetector(
                  onTap: () => Navigator.pop(context, c),
                  child: Container(
                    width: 40,
                    height: 40,
                    decoration: BoxDecoration(
                      color: c,
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.grey),
                    ),
                  ),
                ),
              )
              .toList(),
        ),
      ),
    );
    if (picked != null) {
      _mutate(() => _background = picked);
    }
  }

  void _cycleTextAlign() {
    final e = _selected;
    if (e == null) return;
    _mutate(() {
      e.textAlign = switch (e.textAlign) {
        'left' => 'center',
        'center' => 'right',
        _ => 'left',
      };
    });
  }

  Future<void> _showAlignSheet(EditorElement el) async {
    final width = _draft.width.toDouble();
    final height = _draft.height.toDouble();
    final options = <(String, double?, double?)>[
      ('Left', 0, null),
      ('Center', (width - el.width) / 2, null),
      ('Right', width - el.width, null),
      ('Top', null, 0),
      ('Middle', null, (height - el.height) / 2),
      ('Bottom', null, height - el.height),
    ];
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(
                'Align to canvas',
                style: Theme.of(context).textTheme.titleLarge,
              ),
              const SizedBox(height: 12),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final (label, x, y) in options)
                    OutlinedButton(
                      onPressed: () {
                        Navigator.of(context).pop();
                        _mutate(() {
                          if (x != null) el.x = x;
                          if (y != null) el.y = y;
                        });
                      },
                      child: Text(label),
                    ),
                ],
              ),
            ],
          ),
        ),
      ),
    );
  }

  void _showLayersSheet() {
    showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => StatefulBuilder(
        builder: (context, setModal) => SizedBox(
          height: MediaQuery.of(context).size.height * 0.6,
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
                child: Text(
                  'Layers',
                  style: Theme.of(context).textTheme.titleLarge,
                ),
              ),
              Expanded(
                child: ReorderableListView(
                  onReorderItem: (oldIndex, newIndex) {
                    _mutate(() {
                      final display = _elements.reversed.toList();
                      final item = display.removeAt(oldIndex);
                      display.insert(newIndex, item);
                      _elements
                        ..clear()
                        ..addAll(display.reversed);
                      for (int i = 0; i < _elements.length; i++) {
                        _elements[i].zIndex = i;
                      }
                      _draft = _draft.copyWith(elements: [..._elements]);
                    });
                    setModal(() {});
                  },
                  children: [
                    for (final e in _elements.reversed)
                      ListTile(
                        key: ValueKey(e.id),
                        leading: Icon(_iconFor(e)),
                        title: Text(_labelFor(e)),
                        trailing: Row(
                          mainAxisSize: MainAxisSize.min,
                          children: [
                            IconButton(
                              icon: Icon(
                                e.visible
                                    ? PhosphorIconsRegular.eye
                                    : PhosphorIconsRegular.eyeSlash,
                              ),
                              onPressed: () {
                                e.visible = !e.visible;
                                _updateElement(e);
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              isSelected: e.locked,
                              icon: const Icon(PhosphorIconsRegular.lockSimple),
                              tooltip: e.locked ? 'Unlock' : 'Lock',
                              onPressed: () {
                                e.locked = !e.locked;
                                _updateElement(e);
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              icon: const Icon(PhosphorIconsRegular.copy),
                              tooltip: 'Duplicate',
                              onPressed: () {
                                _duplicateElement(e);
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              icon: const Icon(PhosphorIconsRegular.trash),
                              onPressed: () {
                                _mutate(() {
                                  _draft = _draft.copyWith(
                                    elements: _elements
                                        .where((x) => x.id != e.id)
                                        .toList(),
                                  );
                                  if (_selectedId == e.id) _selectedId = null;
                                });
                                setModal(() {});
                              },
                            ),
                          ],
                        ),
                        selected: e.id == _selectedId,
                        onTap: () {
                          setState(() => _selectedId = e.id);
                          setModal(() {});
                        },
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  IconData _iconFor(EditorElement e) => switch (e.type) {
    ElementType.text => PhosphorIconsRegular.textT,
    ElementType.image => PhosphorIconsRegular.image,
    ElementType.shape => PhosphorIconsRegular.square,
  };

  String _labelFor(EditorElement e) => switch (e.type) {
    ElementType.text => e.text.isEmpty ? 'Text' : e.text,
    ElementType.image => 'Image',
    ElementType.shape => e.shape?.name ?? 'Shape',
  };

  Future<void> _handleTool(_Tool tool) async {
    setState(() => _activeTool = tool);
    switch (tool) {
      case _Tool.templates:
        await _showTemplatesSheet();
        break;
      case _Tool.elements:
        await _showElementsSheet();
        break;
      case _Tool.text:
        _addText();
        break;
      case _Tool.cameraRoll:
        await _showCameraRollSheet();
        break;
      case _Tool.uploads:
        await _showUploadsSheet();
        break;
      case _Tool.background:
        await _pickBackground();
        break;
      case _Tool.layers:
        _showLayersSheet();
        break;
    }
  }

  Future<void> _showTemplatesSheet() async {
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.55,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Templates',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: templates.isEmpty
                  ? Center(
                      child: Text(
                        'No templates yet.',
                        style: Theme.of(context).textTheme.bodyMedium?.copyWith(
                          color: Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    )
                  : ListView(
                      children: [
                        for (final t in templates)
                          ListTile(
                            leading: SizedBox(
                              width: 44,
                              height: 54,
                              child: TemplatePreview(
                                template: t,
                                borderRadius: BorderRadius.circular(6),
                              ),
                            ),
                            title: Text(t.name),
                            subtitle: Text('${t.category} · ${t.sizeLabel}'),
                            onTap: () {
                              Navigator.pop(context);
                              _applyTemplate(t);
                            },
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _showElementsSheet() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: [
            for (final shape in ShapeType.values)
              _sheetTile(PhosphorIconsRegular.shapes, shape.name, () {
                Navigator.pop(context);
                _addShape(shape);
              }),
            _sheetTile(PhosphorIconsRegular.textT, 'Text', () {
              Navigator.pop(context);
              _addText();
            }),
            for (final e in ['😀', '🔥', '✨', '❤️', '⭐', '🎉', '📸', '🚀'])
              _sheetTile(null, e, () {
                Navigator.pop(context);
                _addEmoji(e);
              }, labelAsIcon: true),
          ],
        ),
      ),
    );
  }

  Widget _sheetTile(
    IconData? icon,
    String label,
    VoidCallback onTap, {
    bool labelAsIcon = false,
  }) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56,
            height: 56,
            decoration: BoxDecoration(
              color: Colors.grey.shade100,
              borderRadius: BorderRadius.circular(12),
            ),
            child: Center(
              child: labelAsIcon
                  ? Text(label, style: const TextStyle(fontSize: 26))
                  : Icon(icon, size: 26),
            ),
          ),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Future<void> _showCameraRollSheet() async {
    await showModalBottomSheet(
      context: context,
      builder: (context) => SafeArea(
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            ListTile(
              leading: const Icon(PhosphorIconsRegular.camera),
              title: const Text('Take photo'),
              onTap: () {
                Navigator.pop(context);
                _addImage(ImageSource.camera);
              },
            ),
            ListTile(
              leading: const Icon(PhosphorIconsRegular.images),
              title: const Text('Choose from gallery'),
              onTap: () {
                Navigator.pop(context);
                _addImage(ImageSource.gallery);
              },
            ),
          ],
        ),
      ),
    );
  }

  Future<Uint8List> _renderExport(ExportOptions options) async {
    final prevSelected = _selectedId;
    final prevTransparent = _exportTransparent;
    setState(() {
      _selectedId = null;
      _exportTransparent =
          options.format == ExportFormat.png && options.transparentBackground;
    });
    try {
      await WidgetsBinding.instance.endOfFrame;
      final boundary =
          _canvasKey.currentContext?.findRenderObject()
              as RenderRepaintBoundary?;
      if (boundary == null) {
        throw StateError('Canvas is not ready to export.');
      }
      return await CanvasExporter.encodeBoundary(
        boundary: boundary,
        designWidth: _draft.width,
        options: options,
      );
    } finally {
      if (mounted) {
        setState(() {
          _selectedId = prevSelected;
          _exportTransparent = prevTransparent;
        });
      }
    }
  }

  Future<void> _showExportSheet() async {
    await GlassModalSheet.show<void>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (context) => Material(
        type: MaterialType.transparency,
        child: _ExportSheet(
          draft: _draft,
          onDownload: (options) async {
            final bytes = await _renderExport(options);
            await CanvasExporter.saveToGallery(
              title: _draft.title,
              bytes: bytes,
              options: options,
            );
            if (!mounted) return;
            ScaffoldMessenger.of(this.context).showSnackBar(
              SnackBar(
                content: Text(
                  'Saved ${options.format.name.toUpperCase()} to Gallery '
                  '(${options.sizeLabel(_draft.width, _draft.height)})',
                ),
              ),
            );
          },
          onShare: (options) async {
            final bytes = await _renderExport(options);
            await CanvasExporter.shareBytes(
              title: _draft.title,
              bytes: bytes,
              options: options,
            );
          },
        ),
      ),
    );
  }

  Future<void> _showUploadsSheet() async {
    await _loadUploads();
    if (!mounted) return;
    await showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      builder: (context) => SizedBox(
        height: MediaQuery.of(context).size.height * 0.6,
        child: Column(
          children: [
            Padding(
              padding: const EdgeInsets.all(16),
              child: Text(
                'Uploads',
                style: Theme.of(context).textTheme.titleLarge,
              ),
            ),
            Expanded(
              child: _uploads.isEmpty
                  ? const Center(child: Text('No uploads yet'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate:
                          const SliverGridDelegateWithFixedCrossAxisCount(
                            crossAxisCount: 3,
                            crossAxisSpacing: 8,
                            mainAxisSpacing: 8,
                          ),
                      itemCount: _uploads.length,
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () {
                          Navigator.pop(context);
                          _addImagePath(_uploads[i].path);
                        },
                        child: ClipRRect(
                          borderRadius: BorderRadius.circular(8),
                          child: Image.file(_uploads[i], fit: BoxFit.cover),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return GlassBackdropGroup(
      child: GlassScaffold(
        background: const GlassBackdrop(),
        extendBody: false,
        appBarHeight: 54,
        appBar: GlassAppBar(
          toolbarHeight: 54,
          centerTitle: false,
          leading: GlassIconButton(
            icon: const Icon(PhosphorIconsRegular.caretLeft),
            onPressed: () => Navigator.of(context).maybePop(),
          ),
          title: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                _draft.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: theme.textTheme.titleMedium,
              ),
              Text(_draft.sizeLabel, style: theme.textTheme.labelSmall),
            ],
          ),
          actions: [
            GlassIconButton(
              icon: const Icon(PhosphorIconsRegular.arrowCounterClockwise),
              onPressed: _undoAction,
            ),
            GlassIconButton(
              icon: const Icon(PhosphorIconsRegular.arrowClockwise),
              onPressed: _redoAction,
            ),
            Tooltip(
              message: 'Export',
              child: GlassButton(
                label: 'Export',
                icon: const Icon(PhosphorIconsRegular.export, size: 16),
                style: GlassButtonStyle.prominent,
                tintColor: theme.colorScheme.primary,
                onTap: _showExportSheet,
              ),
            ),
          ],
        ),
        body: Material(
          type: MaterialType.transparency,
          child: LayoutBuilder(
            builder: (context, constraints) {
              final maxWidth = constraints.maxWidth - 36;
              final maxHeight = constraints.maxHeight - 160;
              final aspect = _draft.width / _draft.height;
              final canvasWidth = math.min(maxWidth, maxHeight * aspect);
              final canvasHeight = canvasWidth / aspect;
              final scale = canvasWidth / _draft.width;
              return Column(
                children: [
                  Expanded(
                    child: Center(
                      child: InteractiveViewer(
                        transformationController: _zoom,
                        minScale: 0.8,
                        maxScale: 4,
                        child: GestureDetector(
                          onDoubleTap: () => _zoom.value = Matrix4.identity(),
                          child: Container(
                            width: canvasWidth,
                            height: canvasHeight,
                            decoration: BoxDecoration(
                              color: _background,
                              borderRadius: BorderRadius.circular(8),
                              boxShadow: [
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .06),
                                  blurRadius: 6,
                                  offset: const Offset(0, 2),
                                ),
                                BoxShadow(
                                  color: Colors.black.withValues(alpha: .10),
                                  blurRadius: 28,
                                  offset: const Offset(0, 12),
                                ),
                              ],
                            ),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(8),
                              child: RepaintBoundary(
                                key: _canvasKey,
                                child: ColoredBox(
                                  color: _exportTransparent
                                      ? Colors.transparent
                                      : _background,
                                  child: Stack(
                                    children: [
                                      for (final e
                                          in [..._elements]..sort(
                                            (a, b) =>
                                                a.zIndex.compareTo(b.zIndex),
                                          ))
                                        if (e.visible)
                                          _ElementView(
                                            element: e,
                                            scale: scale,
                                            selected: e.id == _selectedId,
                                            canvasSize: Size(
                                              canvasWidth,
                                              canvasHeight,
                                            ),
                                            onSelect: () => setState(
                                              () => _selectedId = e.id,
                                            ),
                                            onChanged: _updateElementLive,
                                            onGestureStart: _startGesture,
                                            onGestureEnd: _endGesture,
                                            onEdit: () => _replaceImage(e),
                                            designSize: Size(
                                              _draft.width.toDouble(),
                                              _draft.height.toDouble(),
                                            ),
                                          ),
                                      if (_elements.isEmpty)
                                        Positioned.fill(
                                          child: IgnorePointer(
                                            child: Center(
                                              child: Padding(
                                                padding: const EdgeInsets.all(
                                                  24,
                                                ),
                                                child: Text(
                                                  'Tap Text, Elements or '
                                                  'Templates below to start',
                                                  textAlign: TextAlign.center,
                                                  style: Theme.of(context)
                                                      .textTheme
                                                      .bodyMedium
                                                      ?.copyWith(
                                                        color: Theme.of(context)
                                                            .colorScheme
                                                            .onSurfaceVariant,
                                                      ),
                                                ),
                                              ),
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
                      ),
                    ),
                  ),
                  if (_selected != null)
                    _SelectionActions(
                      element: _selected!,
                      onColor: () => _pickColor(_selected!),
                      onFont: () => _pickFont(_selected!),
                      onReplaceImage: () => _replaceImage(_selected!),
                      onFontSize: (v) {
                        _selected!.fontSize = v;
                        _updateElementLive(_selected!);
                      },
                      onFontSizeStart: _startGesture,
                      onFontSizeEnd: _endGesture,
                      onBold: () => _mutate(() {
                        _selected!.bold = !_selected!.bold;
                      }),
                      onItalic: () => _mutate(() {
                        _selected!.italic = !_selected!.italic;
                      }),
                      onTextAlign: _cycleTextAlign,
                      onImageFit: () => _mutate(() {
                        _selected!.imageFit = _selected!.imageFit == 'cover'
                            ? 'contain'
                            : 'cover';
                      }),
                      onOpacity: (v) {
                        _selected!.opacity = v;
                        _updateElementLive(_selected!);
                      },
                      onOpacityStart: _startGesture,
                      onOpacityEnd: _endGesture,
                      onAspectLock: () => _mutate(() {
                        _selected!.lockAspect = !_selected!.lockAspect;
                      }),
                      onAlign: () => _showAlignSheet(_selected!),
                      onDuplicate: _duplicateSelected,
                      onBringFront: _bringFront,
                      onSendBack: _sendBack,
                      onDelete: _deleteSelected,
                    ),
                  _EditorBottomBar(
                    activeTool: _activeTool,
                    onTool: (tool) => _handleTool(tool),
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}

class _ElementView extends StatefulWidget {
  const _ElementView({
    required this.element,
    required this.scale,
    required this.selected,
    required this.canvasSize,
    required this.onSelect,
    required this.onChanged,
    required this.onGestureStart,
    required this.onGestureEnd,
    required this.onEdit,
    required this.designSize,
  });

  final EditorElement element;
  final double scale;
  final bool selected;
  final Size canvasSize;
  final VoidCallback onSelect;
  final ValueChanged<EditorElement> onChanged;
  final VoidCallback onGestureStart;
  final VoidCallback onGestureEnd;
  final VoidCallback onEdit;
  final Size designSize;

  @override
  State<_ElementView> createState() => _ElementViewState();
}

class _ElementViewState extends State<_ElementView> {
  double _startAngle = 0;
  double _startRotation = 0;
  double _startWidth = 0;
  double _startHeight = 0;
  bool _editing = false;
  TextEditingController? _textController;
  FocusNode? _focusNode;

  @override
  void dispose() {
    _textController?.dispose();
    _focusNode?.dispose();
    super.dispose();
  }

  /// Canva-style inline editing: the text layer becomes a field in place,
  /// and every keystroke updates the element (one undo step per session).
  void _beginEdit() {
    final e = widget.element;
    widget.onSelect();
    widget.onGestureStart();
    final controller = TextEditingController(text: e.text);
    controller.addListener(() {
      e.text = controller.text;
      widget.onChanged(e);
    });
    final focus = FocusNode()..addListener(_handleFocusChange);
    setState(() {
      _editing = true;
      _textController = controller;
      _focusNode = focus;
    });
    WidgetsBinding.instance.addPostFrameCallback((_) => focus.requestFocus());
  }

  void _handleFocusChange() {
    if (_editing && _focusNode?.hasFocus == false) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (_editing) _finishEdit();
      });
    }
  }

  void _finishEdit() {
    widget.onGestureEnd();
    _focusNode?.removeListener(_handleFocusChange);
    _textController?.dispose();
    _focusNode?.dispose();
    _textController = null;
    _focusNode = null;
    if (mounted) setState(() => _editing = false);
  }

  Offset? _elementCenter() {
    final box = context.findRenderObject() as RenderBox?;
    if (box == null) return null;
    return box.localToGlobal(box.size.center(Offset.zero));
  }

  void _rotateStart(DragStartDetails details) {
    widget.onSelect();
    widget.onGestureStart();
    final center = _elementCenter();
    if (center == null) return;
    final vector = details.globalPosition - center;
    _startAngle = math.atan2(vector.dy, vector.dx);
    _startRotation = widget.element.rotation;
  }

  void _rotateUpdate(DragUpdateDetails details) {
    final e = widget.element;
    if (e.locked) return;
    final center = _elementCenter();
    if (center == null) return;
    final vector = details.globalPosition - center;
    final angle = math.atan2(vector.dy, vector.dx);
    e.rotation = _startRotation + (angle - _startAngle);
    widget.onChanged(e);
  }

  /// Soft-snaps to canvas edges and centre while dragging.
  void _snapToCanvas(EditorElement e, double s) {
    final threshold = 8 / s;
    final maxX = widget.designSize.width - e.width;
    final maxY = widget.designSize.height - e.height;
    for (final target in [0.0, maxX / 2, maxX]) {
      if ((e.x - target).abs() < threshold) {
        e.x = target;
        break;
      }
    }
    for (final target in [0.0, maxY / 2, maxY]) {
      if ((e.y - target).abs() < threshold) {
        e.y = target;
        break;
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final s = widget.scale;
    final left = e.x * s;
    final top = e.y * s;
    final w = e.width * s;
    final h = e.height * s;
    final passThrough =
        e.locked &&
        e.type == ElementType.shape &&
        (e.gradientEndColor != null || e.color.a == 0);
    return Positioned(
      left: left,
      top: top,
      child: IgnorePointer(
        ignoring: passThrough,
        child: GestureDetector(
          onTap: widget.onSelect,
          onDoubleTap: _editing
              ? null
              : () {
                  if (e.type == ElementType.text) {
                    _beginEdit();
                  } else if (e.type == ElementType.image) {
                    widget.onEdit();
                  }
                },
          onPanStart: _editing
              ? null
              : (_) {
                  widget.onSelect();
                  widget.onGestureStart();
                },
          onPanUpdate: _editing
              ? null
              : (d) {
                  if (e.locked) return;
                  e.x += d.delta.dx / s;
                  e.y += d.delta.dy / s;
                  _snapToCanvas(e, s);
                  widget.onChanged(e);
                },
          onPanEnd: _editing ? null : (_) => widget.onGestureEnd(),
          onPanCancel: _editing ? null : widget.onGestureEnd,
          child: Transform.rotate(
            angle: e.rotation,
            child: Opacity(
              opacity: e.opacity,
              child: Stack(
                clipBehavior: Clip.none,
                children: [
                  _editing ? _buildTextEditor(e, w, h) : _render(e, w, h),
                  if (!_editing && widget.selected && !e.locked) ...[
                    Positioned.fill(
                      child: Container(
                        decoration: BoxDecoration(
                          border: Border.all(color: Colors.blue, width: 1.5),
                        ),
                      ),
                    ),
                    _handle(Alignment.topLeft, s),
                    _handle(Alignment.topRight, s),
                    _handle(Alignment.bottomLeft, s),
                    _handle(Alignment.bottomRight, s),
                    _rotateHandle(w),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _handle(Alignment align, double s) {
    const hit = 32.0;
    const half = hit / 2;
    return Positioned(
      left: align.x < 0 ? -half : null,
      right: align.x > 0 ? -half : null,
      top: align.y < 0 ? -half : null,
      bottom: align.y > 0 ? -half : null,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: (_) {
          _startWidth = widget.element.width;
          _startHeight = widget.element.height;
          widget.onGestureStart();
        },
        onPanUpdate: (d) {
          final e = widget.element;
          if (e.locked) return;
          final dx = d.delta.dx / s;
          final dy = d.delta.dy / s;
          if (align == Alignment.topLeft) {
            e.width = (e.width - dx).clamp(20.0, 10000.0);
            e.height = (e.height - dy).clamp(20.0, 10000.0);
            e.x += dx;
            e.y += dy;
          } else if (align == Alignment.topRight) {
            e.width = (e.width + dx).clamp(20.0, 10000.0);
            e.height = (e.height - dy).clamp(20.0, 10000.0);
            e.y += dy;
          } else if (align == Alignment.bottomLeft) {
            e.width = (e.width - dx).clamp(20.0, 10000.0);
            e.height = (e.height + dy).clamp(20.0, 10000.0);
            e.x += dx;
          } else {
            e.width = (e.width + dx).clamp(20.0, 10000.0);
            e.height = (e.height + dy).clamp(20.0, 10000.0);
          }
          if (e.lockAspect && _startHeight > 0) {
            final height = (e.width * (_startHeight / _startWidth)).clamp(
              20.0,
              10000.0,
            );
            if (align.y < 0) e.y += e.height - height;
            e.height = height;
          }
          widget.onChanged(e);
        },
        onPanEnd: (_) => widget.onGestureEnd(),
        onPanCancel: widget.onGestureEnd,
        child: SizedBox(
          width: hit,
          height: hit,
          child: Center(
            child: Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                color: Colors.white,
                border: Border.all(color: Colors.blue),
                shape: BoxShape.circle,
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _rotateHandle(double w) {
    return Positioned(
      left: w / 2 - 17,
      top: -34,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onPanStart: _rotateStart,
        onPanUpdate: _rotateUpdate,
        onPanEnd: (_) => widget.onGestureEnd(),
        onPanCancel: widget.onGestureEnd,
        child: SizedBox(
          width: 34,
          height: 34,
          child: Center(
            child: Container(
              width: 22,
              height: 22,
              decoration: BoxDecoration(
                color: Colors.white,
                shape: BoxShape.circle,
                border: Border.all(color: Colors.blue),
              ),
              child: const Icon(
                PhosphorIconsRegular.arrowClockwise,
                size: 13,
                color: Colors.blue,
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

  Widget _buildTextEditor(EditorElement e, double w, double h) {
    final isVariable = editorFonts.any(
      (f) => f.family == e.fontFamily && f.variableWeight,
    );
    return SizedBox(
      width: w,
      height: h,
      child: TextField(
        controller: _textController,
        focusNode: _focusNode,
        expands: true,
        maxLines: null,
        textAlign: switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        },
        textAlignVertical: TextAlignVertical.center,
        cursorColor: e.color,
        onTapOutside: (_) => _focusNode?.unfocus(),
        style: TextStyle(
          fontSize: e.fontSize * widget.scale,
          fontFamily: e.fontFamily,
          height: e.lineHeight,
          fontVariations: isVariable
              ? [FontVariation('wght', e.bold ? 700 : 400)]
              : null,
          color: e.color,
          fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
          fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
        ),
        decoration: const InputDecoration(
          isDense: true,
          filled: false,
          contentPadding: EdgeInsets.zero,
          border: InputBorder.none,
          enabledBorder: InputBorder.none,
          focusedBorder: InputBorder.none,
        ),
      ),
    );
  }

  Widget _render(EditorElement e, double w, double h) {
    switch (e.type) {
      case ElementType.text:
        final isVariable = editorFonts.any(
          (f) => f.family == e.fontFamily && f.variableWeight,
        );
        final align = switch (e.textAlign) {
          'left' => TextAlign.left,
          'right' => TextAlign.right,
          _ => TextAlign.center,
        };
        final boxAlign = switch (e.textAlign) {
          'left' => Alignment.centerLeft,
          'right' => Alignment.centerRight,
          _ => Alignment.center,
        };
        return Container(
          width: w,
          height: h,
          alignment: boxAlign,
          child: Text(
            e.text,
            textAlign: align,
            style: TextStyle(
              fontSize: e.fontSize * widget.scale,
              fontFamily: e.fontFamily,
              height: e.lineHeight,
              fontVariations: isVariable
                  ? [FontVariation('wght', e.bold ? 700 : 400)]
                  : null,
              color: e.color,
              fontWeight: e.bold ? FontWeight.bold : FontWeight.normal,
              fontStyle: e.italic ? FontStyle.italic : FontStyle.normal,
            ),
          ),
        );
      case ElementType.shape:
        return CustomPaint(
          size: Size(w, h),
          painter: _ShapePainter(e, widget.scale),
        );
      case ElementType.image:
        final isCircle = e.shape == ShapeType.circle;
        final scaledStroke = e.strokeWidth * widget.scale;
        final content = e.imagePath == null
            ? Container(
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
                      PhosphorIconsRegular.image,
                      size: (math.min(w, h) * (isCircle ? 0.28 : 0.14)).clamp(
                        16.0,
                        44.0,
                      ),
                      color: const Color(0xFF171513).withValues(alpha: .55),
                    ),
                    const SizedBox(height: 4),
                    Text(
                      e.text.isEmpty ? 'Add photo' : e.text,
                      style: TextStyle(
                        fontSize: (math.min(w, h) * (isCircle ? 0.1 : 0.042))
                            .clamp(9.0, 14.0),
                        fontWeight: FontWeight.w600,
                        color: const Color(0xFF171513).withValues(alpha: .65),
                      ),
                    ),
                  ],
                ),
              )
            : e.imagePath!.startsWith('asset:')
            ? Image.asset(
                e.imagePath!.substring(6),
                width: w,
                height: h,
                fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
                cacheWidth: _decodeWidth(w),
              )
            : Image.file(
                File(e.imagePath!),
                width: w,
                height: h,
                fit: e.imageFit == 'contain' ? BoxFit.contain : BoxFit.cover,
                cacheWidth: _decodeWidth(w),
              );
        final clipped = isCircle
            ? ClipOval(
                child: SizedBox(width: w, height: h, child: content),
              )
            : SizedBox(width: w, height: h, child: content);
        if (scaledStroke <= 0 || e.strokeColor == null) return clipped;
        return Stack(
          children: [
            clipped,
            Positioned.fill(
              child: IgnorePointer(
                child: DecoratedBox(
                  decoration: BoxDecoration(
                    shape: isCircle ? BoxShape.circle : BoxShape.rectangle,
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
    }
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.e, this.scale);
  final EditorElement e;
  final double scale;
  @override
  void paint(Canvas canvas, Size size) {
    final rect = Rect.fromLTWH(0, 0, size.width, size.height);
    final paint = Paint()..style = PaintingStyle.fill;
    if (e.gradientEndColor != null) {
      paint.shader = buildSmoothFadeGradient(
        e.color,
        e.gradientEndColor!,
      ).createShader(rect);
    } else {
      paint.color = e.color;
    }
    final scaledStroke = e.strokeWidth * scale;
    final strokeRect = scaledStroke > 0 ? rect.deflate(scaledStroke / 2) : rect;
    final stroke = Paint()
      ..color = e.strokeColor ?? Colors.transparent
      ..style = PaintingStyle.stroke
      ..strokeWidth = scaledStroke;
    switch (e.shape) {
      case ShapeType.rectangle:
        canvas.drawRect(rect, paint);
        if (scaledStroke > 0) {
          canvas.drawRect(strokeRect, stroke);
        }
        break;
      case ShapeType.circle:
        canvas.drawOval(rect, paint);
        if (scaledStroke > 0) {
          canvas.drawOval(strokeRect, stroke);
        }
        break;
      case ShapeType.triangle:
        final path = Path()
          ..moveTo(size.width / 2, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(path, paint);
        if (scaledStroke > 0) {
          canvas.drawPath(path, stroke);
        }
        break;
      case ShapeType.line:
        canvas.drawLine(
          Offset(0, size.height / 2),
          Offset(size.width, size.height / 2),
          Paint()
            ..color = e.color
            ..strokeWidth = scaledStroke == 0 ? 4 * scale : scaledStroke,
        );
        break;
      case ShapeType.star:
        final path = _starPath(size);
        canvas.drawPath(path, paint);
        if (scaledStroke > 0) {
          canvas.drawPath(path, stroke);
        }
        break;
      default:
        canvas.drawRect(rect, paint);
    }
  }

  Path _starPath(Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final r = math.min(size.width, size.height) / 2;
    final inner = r * 0.4;
    final path = Path();
    for (int i = 0; i < 10; i++) {
      final angle = (i * math.pi / 5) - math.pi / 2;
      final rad = i.isEven ? r : inner;
      final x = cx + rad * math.cos(angle);
      final y = cy + rad * math.sin(angle);
      if (i == 0) {
        path.moveTo(x, y);
      } else {
        path.lineTo(x, y);
      }
    }
    path.close();
    return path;
  }

  @override
  bool shouldRepaint(covariant CustomPainter oldDelegate) => true;
}

class _SelectionActions extends StatelessWidget {
  const _SelectionActions({
    required this.element,
    required this.onColor,
    required this.onFont,
    required this.onReplaceImage,
    required this.onImageFit,
    required this.onFontSize,
    required this.onFontSizeStart,
    required this.onFontSizeEnd,
    required this.onBold,
    required this.onItalic,
    required this.onTextAlign,
    required this.onOpacity,
    required this.onOpacityStart,
    required this.onOpacityEnd,
    required this.onAspectLock,
    required this.onAlign,
    required this.onDuplicate,
    required this.onBringFront,
    required this.onSendBack,
    required this.onDelete,
  });

  final EditorElement element;
  final VoidCallback onColor;
  final VoidCallback onFont;
  final VoidCallback onReplaceImage;
  final VoidCallback onImageFit;
  final ValueChanged<double> onFontSize;
  final VoidCallback onFontSizeStart;
  final VoidCallback onFontSizeEnd;
  final VoidCallback onBold;
  final VoidCallback onItalic;
  final VoidCallback onTextAlign;
  final ValueChanged<double> onOpacity;
  final VoidCallback onOpacityStart;
  final VoidCallback onOpacityEnd;
  final VoidCallback onAspectLock;
  final VoidCallback onAlign;
  final VoidCallback onDuplicate;
  final VoidCallback onBringFront;
  final VoidCallback onSendBack;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(14, 0, 14, 8),
      child: AdaptiveGlass(
        shape: const LiquidRoundedSuperellipse(borderRadius: 22),
        settings: appGlassSettings.copyWith(
          glassColor: const Color(0xAAFFFFFF),
        ),
        useOwnLayer: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 2),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                if (element.type == ElementType.image) ...[
                  IconButton(
                    onPressed: onReplaceImage,
                    icon: const Icon(PhosphorIconsRegular.images),
                    tooltip: 'Add or replace photo',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onImageFit,
                    icon: Icon(
                      element.imageFit == 'cover'
                          ? PhosphorIconsRegular.arrowsOutSimple
                          : PhosphorIconsRegular.arrowsInSimple,
                    ),
                    tooltip: element.imageFit == 'cover' ? 'Fill' : 'Fit',
                    iconSize: 20,
                  ),
                ],
                IconButton(
                  onPressed: onColor,
                  icon: const Icon(PhosphorIconsRegular.paintBrush),
                  tooltip: 'Color',
                  iconSize: 20,
                ),
                if (element.type == ElementType.text) ...[
                  IconButton(
                    onPressed: onFont,
                    icon: const Icon(PhosphorIconsRegular.textAa),
                    tooltip: 'Font',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onBold,
                    isSelected: element.bold,
                    icon: const Icon(PhosphorIconsRegular.textB),
                    tooltip: 'Bold',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onItalic,
                    isSelected: element.italic,
                    icon: const Icon(PhosphorIconsRegular.textItalic),
                    tooltip: 'Italic',
                    iconSize: 20,
                  ),
                  IconButton(
                    onPressed: onTextAlign,
                    icon: Icon(switch (element.textAlign) {
                      'left' => PhosphorIconsRegular.textAlignLeft,
                      'right' => PhosphorIconsRegular.textAlignRight,
                      _ => PhosphorIconsRegular.textAlignCenter,
                    }),
                    tooltip: 'Text align',
                    iconSize: 20,
                  ),
                  SizedBox(
                    width: 120,
                    child: Slider(
                      value: element.fontSize.clamp(8, 120),
                      min: 8,
                      max: 120,
                      onChangeStart: (_) => onFontSizeStart(),
                      onChanged: onFontSize,
                      onChangeEnd: (_) => onFontSizeEnd(),
                    ),
                  ),
                ],
                Tooltip(
                  message: 'Opacity',
                  child: SizedBox(
                    width: 110,
                    child: Slider(
                      value: element.opacity.clamp(0.0, 1.0),
                      onChangeStart: (_) => onOpacityStart(),
                      onChanged: onOpacity,
                      onChangeEnd: (_) => onOpacityEnd(),
                    ),
                  ),
                ),
                IconButton(
                  onPressed: onAspectLock,
                  isSelected: element.lockAspect,
                  icon: const Icon(PhosphorIconsRegular.lockSimple),
                  tooltip: 'Lock aspect ratio',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onAlign,
                  icon: const Icon(PhosphorIconsRegular.cornersOut),
                  tooltip: 'Align to canvas',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDuplicate,
                  icon: const Icon(PhosphorIconsRegular.copy),
                  tooltip: 'Duplicate',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onBringFront,
                  icon: const Icon(PhosphorIconsRegular.selectionForeground),
                  tooltip: 'Bring to front',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onSendBack,
                  icon: const Icon(PhosphorIconsRegular.selectionBackground),
                  tooltip: 'Send to back',
                  iconSize: 20,
                ),
                IconButton(
                  onPressed: onDelete,
                  icon: const Icon(PhosphorIconsRegular.trash),
                  tooltip: 'Delete',
                  iconSize: 20,
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _EditorBottomBar extends StatelessWidget {
  const _EditorBottomBar({required this.activeTool, required this.onTool});

  final _Tool? activeTool;
  final ValueChanged<_Tool> onTool;

  @override
  Widget build(BuildContext context) {
    final items = <(_Tool, IconData, String)>[
      (_Tool.templates, PhosphorIconsRegular.layout, 'Templates'),
      (_Tool.elements, PhosphorIconsRegular.shapes, 'Elements'),
      (_Tool.text, PhosphorIconsRegular.textT, 'Text'),
      (_Tool.cameraRoll, PhosphorIconsRegular.camera, 'Camera roll'),
      (_Tool.uploads, PhosphorIconsRegular.cloudArrowUp, 'Uploads'),
      (_Tool.background, PhosphorIconsRegular.palette, 'BG color'),
      (_Tool.layers, PhosphorIconsRegular.stack, 'Layers'),
    ];
    final theme = Theme.of(context);
    return Container(
      decoration: BoxDecoration(
        color: Colors.white,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 6),
          child: SingleChildScrollView(
            scrollDirection: Axis.horizontal,
            child: Row(
              children: [
                for (final item in items)
                  _BottomTool(
                    icon: item.$2,
                    label: item.$3,
                    selected: activeTool == item.$1,
                    onTap: () => onTool(item.$1),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}

class _BottomTool extends StatelessWidget {
  const _BottomTool({
    required this.icon,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final color = selected
        ? theme.colorScheme.primary
        : theme.colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      borderRadius: BorderRadius.circular(12),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 2),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 5),
              decoration: BoxDecoration(
                color: selected
                    ? theme.colorScheme.primary.withValues(alpha: .10)
                    : Colors.transparent,
                borderRadius: BorderRadius.circular(10),
              ),
              child: Icon(icon, size: 22, color: color),
            ),
            const SizedBox(height: 3),
            Text(
              label,
              style: TextStyle(
                fontFamily: 'Poppins',
                fontSize: 10.5,
                color: color,
                fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _ExportSheet extends StatefulWidget {
  const _ExportSheet({
    required this.draft,
    required this.onDownload,
    required this.onShare,
  });

  final Draft draft;
  final Future<void> Function(ExportOptions options) onDownload;
  final Future<void> Function(ExportOptions options) onShare;

  @override
  State<_ExportSheet> createState() => _ExportSheetState();
}

class _ExportSheetState extends State<_ExportSheet> {
  static const _scales = <double>[0.5, 1.0, 2.0, 3.0];

  ExportFormat _format = ExportFormat.png;
  int _scaleIndex = 1; // 1.0x default
  int _quality = 90;
  bool _transparent = false;
  bool _busy = false;

  ExportOptions get _options => ExportOptions(
    format: _format,
    scale: _scales[_scaleIndex],
    quality: _quality,
    transparentBackground: _transparent,
  );

  String get _qualityLabel {
    if (_quality >= 90) return 'Best quality';
    if (_quality >= 70) return 'Balanced';
    return 'Smaller file';
  }

  Future<void> _run(Future<void> Function(ExportOptions options) action) async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await action(_options);
      if (mounted) Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context)
          .showSnackBar(SnackBar(content: Text('Export failed: $e')));
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final options = _options;
    final scaleText = _scales[_scaleIndex] % 1 == 0
        ? '${_scales[_scaleIndex].toInt()}×'
        : '${_scales[_scaleIndex]}×';
    return SafeArea(
      child: SingleChildScrollView(
        padding: const EdgeInsets.fromLTRB(20, 16, 20, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Row(
              children: [
                Expanded(
                  child: Text('Export', style: theme.textTheme.titleLarge),
                ),
                Text(
                  options.sizeLabel(widget.draft.width, widget.draft.height),
                  style: theme.textTheme.labelMedium?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                    fontWeight: FontWeight.w600,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 16),
            Text('File type', style: theme.textTheme.labelLarge),
            const SizedBox(height: 8),
            SegmentedButton<ExportFormat>(
              segments: const [
                ButtonSegment(value: ExportFormat.png, label: Text('PNG')),
                ButtonSegment(value: ExportFormat.jpg, label: Text('JPG')),
              ],
              selected: {_format},
              onSelectionChanged: _busy
                  ? null
                  : (s) => setState(() => _format = s.first),
            ),
            const SizedBox(height: 16),
            Row(
              children: [
                Text('Size', style: theme.textTheme.labelLarge),
                const Spacer(),
                Text(
                  scaleText,
                  style: theme.textTheme.labelLarge?.copyWith(
                    color: theme.colorScheme.primary,
                  ),
                ),
              ],
            ),
            Slider(
              value: _scaleIndex.toDouble(),
              min: 0,
              max: (_scales.length - 1).toDouble(),
              divisions: _scales.length - 1,
              label: scaleText,
              onChanged: _busy
                  ? null
                  : (v) => setState(() => _scaleIndex = v.round()),
            ),
            if (_format == ExportFormat.jpg) ...[
              const SizedBox(height: 8),
              Row(
                children: [
                  Text('Quality', style: theme.textTheme.labelLarge),
                  const Spacer(),
                  Text(
                    '$_quality% · $_qualityLabel',
                    style: theme.textTheme.labelMedium?.copyWith(
                      color: theme.colorScheme.primary,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
              Slider(
                value: _quality.toDouble(),
                min: 10,
                max: 100,
                divisions: 18,
                label: '$_quality%',
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _quality = v.round()),
              ),
            ] else ...[
              SwitchListTile(
                contentPadding: EdgeInsets.zero,
                title: const Text('Transparent background'),
                value: _transparent,
                onChanged: _busy
                    ? null
                    : (v) => setState(() => _transparent = v),
              ),
            ],
            const SizedBox(height: 16),
            FilledButton.icon(
              onPressed: _busy ? null : () => _run(widget.onDownload),
              icon: _busy
                  ? const SizedBox(
                      width: 18,
                      height: 18,
                      child: CircularProgressIndicator(
                        strokeWidth: 2,
                        color: Colors.white,
                      ),
                    )
                  : const Icon(PhosphorIconsRegular.downloadSimple, size: 20),
              label: Text(
                _busy
                    ? 'Exporting…'
                    : 'Save ${options.format.name.toUpperCase()} to Gallery',
              ),
            ),
            const SizedBox(height: 10),
            OutlinedButton.icon(
              onPressed: _busy ? null : () => _run(widget.onShare),
              icon: const Icon(PhosphorIconsRegular.shareNetwork, size: 18),
              label: const Text('Share'),
              style: OutlinedButton.styleFrom(
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(10),
                ),
                padding: const EdgeInsets.symmetric(vertical: 13),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
