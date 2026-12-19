import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../data/catalog.dart';
import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import '../services/draft_store.dart';
import '../services/font_store.dart';

enum _Tool { templates, elements, text, cameraRoll, uploads, background, layers }

class _EditorTemplate {
  const _EditorTemplate(this.name, this.background, this.build);
  final String name;
  final Color background;
  final List<EditorElement> Function(double w, double h, String Function() id) build;
}

final List<_EditorTemplate> _editorTemplates = [
  _EditorTemplate('Bold headline', const Color(0xFF111111), (w, h, id) => [
        EditorElement(id: id(), type: ElementType.text, x: w * .1, y: h * .34, width: w * .8, height: h * .18, text: 'YOUR BIG IDEA', fontSize: w * .09, bold: true, color: Colors.white),
        EditorElement(id: id(), type: ElementType.text, x: w * .1, y: h * .54, width: w * .8, height: h * .1, text: 'Say it in one line.', fontSize: w * .035, color: const Color(0xFFBBBBBB)),
      ]),
  _EditorTemplate('Quote', const Color(0xFFFFF3E0), (w, h, id) => [
        EditorElement(id: id(), type: ElementType.text, x: w * .12, y: h * .3, width: w * .76, height: h * .3, text: '“Simplicity is the ultimate sophistication.”', fontSize: w * .055, italic: true, color: const Color(0xFF4E342E)),
        EditorElement(id: id(), type: ElementType.text, x: w * .12, y: h * .66, width: w * .76, height: h * .08, text: '— Leonardo da Vinci', fontSize: w * .03, color: const Color(0xFF8D6E63)),
      ]),
  _EditorTemplate('Sale badge', const Color(0xFFFFE4EC), (w, h, id) => [
        EditorElement(id: id(), type: ElementType.shape, x: w * .22, y: h * .22, width: w * .56, height: w * .56, shape: ShapeType.circle, color: const Color(0xFFEC5F8F)),
        EditorElement(id: id(), type: ElementType.text, x: w * .2, y: h * .4, width: w * .6, height: h * .14, text: 'SALE', fontSize: w * .11, bold: true, color: Colors.white),
        EditorElement(id: id(), type: ElementType.text, x: w * .2, y: h * .55, width: w * .6, height: h * .08, text: '50% OFF', fontSize: w * .04, bold: true, color: Colors.white),
      ]),
  _EditorTemplate('Minimal poster', const Color(0xFF1A1A2E), (w, h, id) => [
        EditorElement(id: id(), type: ElementType.shape, x: w * .1, y: h * .1, width: w * .8, height: h * .8, shape: ShapeType.rectangle, color: const Color(0xFF16213E), strokeColor: const Color(0xFF6C3CE9), strokeWidth: w * .006),
        EditorElement(id: id(), type: ElementType.text, x: w * .18, y: h * .3, width: w * .64, height: h * .2, text: 'EVENT\nNIGHT', fontSize: w * .1, bold: true, color: Colors.white),
        EditorElement(id: id(), type: ElementType.text, x: w * .18, y: h * .62, width: w * .64, height: h * .08, text: 'FRIDAY · 8 PM', fontSize: w * .032, color: const Color(0xFF9D8DF1)),
      ]),
];

class CanvasScreen extends StatefulWidget {
  const CanvasScreen({super.key, required this.draft});

  final Draft draft;

  @override
  State<CanvasScreen> createState() => _CanvasScreenState();
}

class _CanvasScreenState extends State<CanvasScreen> {
  late Draft _draft;
  String? _selectedId;
  final List<List<EditorElement>> _undo = [];
  final List<List<EditorElement>> _redo = [];
  Color _background = const Color(0xFFFFFFFF);
  final ImagePicker _picker = ImagePicker();
  _Tool? _activeTool;
  List<File> _uploads = const [];
  int _idCounter = 0;

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _background = _draft.backgroundColor;
    _loadUploads();
  }

  List<EditorElement> get _elements => _draft.elements;
  EditorElement? get _selected {
    if (_selectedId == null) return null;
    for (final e in _elements) {
      if (e.id == _selectedId) return e;
    }
    return null;
  }

  void _pushHistory() {
    _undo.add(_elements.map((e) => e.copy()).toList());
    if (_undo.length > 50) _undo.removeAt(0);
    _redo.clear();
  }

  Future<void> _save() async {
    final snapshot = _draft.copyWith(
      elements: _elements.map((e) => e.copy()).toList(),
      backgroundColor: _background,
    );
    _draft = _draft.copyWith(backgroundColor: _background);
    await DraftStore.upsert(snapshot);
  }

  void _mutate(void Function() fn, {bool history = true}) {
    if (history) _pushHistory();
    setState(fn);
    _save();
  }

  void _undoAction() {
    if (_undo.isEmpty) return;
    _redo.add(_elements.map((e) => e.copy()).toList());
    final prev = _undo.removeLast();
    setState(() => _draft = _draft.copyWith(elements: prev));
    _save();
  }

  void _redoAction() {
    if (_redo.isEmpty) return;
    _undo.add(_elements.map((e) => e.copy()).toList());
    final next = _redo.removeLast();
    setState(() => _draft = _draft.copyWith(elements: next));
    _save();
  }

  String _newId() => '${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  void _addElement(EditorElement el) {
    _mutate(() {
      el.zIndex = _elements.isEmpty ? 0 : _elements.map((e) => e.zIndex).reduce(math.max) + 1;
      _draft = _draft.copyWith(elements: [..._elements, el]);
      _selectedId = el.id;
    });
  }

  void _addText() {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(EditorElement(
      id: _newId(),
      type: ElementType.text,
      x: w * 0.25,
      y: h * 0.4,
      width: w * 0.5,
      height: 80,
      text: 'Double-tap to edit',
    ));
  }

  void _addShape(ShapeType shape) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(EditorElement(
      id: _newId(),
      type: ElementType.shape,
      x: w * 0.3,
      y: h * 0.3,
      width: w * 0.4,
      height: h * 0.25,
      shape: shape,
      color: const Color(0xFF6C3CE9),
    ));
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
      final files = folder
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

  Future<void> _addImage(ImageSource source) async {
    final picked = await _picker.pickImage(source: source);
    if (picked == null) return;
    final folder = await _uploadsDir();
    final ext = picked.path.split('.').last.toLowerCase();
    final dest = File('${folder.path}/${_newId()}.${ext.isEmpty ? 'png' : ext}');
    await File(picked.path).copy(dest.path);
    await _loadUploads();
    _addImagePath(dest.path);
  }

  void _addImagePath(String path) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(EditorElement(
      id: _newId(),
      type: ElementType.image,
      x: w * 0.2,
      y: h * 0.2,
      width: w * 0.6,
      height: h * 0.4,
      imagePath: path,
    ));
  }

  void _applyTemplate(_EditorTemplate template) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    final built = template.build(w, h, _newId);
    for (int i = 0; i < built.length; i++) {
      built[i].zIndex = i;
    }
    _mutate(() {
      _draft = _draft.copyWith(elements: built, backgroundColor: template.background);
      _background = template.background;
      _selectedId = null;
    });
  }

  void _addEmoji(String emoji) {
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(EditorElement(
      id: _newId(),
      type: ElementType.text,
      x: w * 0.35,
      y: h * 0.35,
      width: w * 0.3,
      height: w * 0.3,
      text: emoji,
      fontSize: w * 0.2,
      color: Colors.black,
    ));
  }

  void _deleteSelected() {
    if (_selectedId == null) return;
    _mutate(() {
      _draft = _draft.copyWith(elements: _elements.where((e) => e.id != _selectedId).toList());
      _selectedId = null;
    });
  }

  void _duplicateSelected() {
    final sel = _selected;
    if (sel == null) return;
    final copy = sel.copy(id: _newId())
      ..x += 20
      ..y += 20;
    _addElement(copy);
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
      Colors.black, Colors.white, const Color(0xFF6C3CE9), Colors.red, Colors.orange,
      Colors.yellow, Colors.green, Colors.blue, Colors.pink, Colors.brown, Colors.grey,
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors.map((c) => GestureDetector(
            onTap: () => Navigator.pop(context, c),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.grey))),
          )).toList(),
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
                          child: Text('Font', style: Theme.of(context).textTheme.titleLarge),
                        ),
                        FilledButton.icon(
                          onPressed: () async {
                            try {
                              final imported = await FontStore.importFromPicker();
                              if (imported == null || !context.mounted) return;
                              Navigator.pop(context, imported.family);
                            } catch (e) {
                              if (!context.mounted) return;
                              ScaffoldMessenger.of(context).showSnackBar(
                                SnackBar(content: Text('Could not import font: $e')),
                              );
                            }
                          },
                          icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 16),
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
                        style: Theme.of(context).textTheme.labelMedium?.copyWith(
                              color: Theme.of(context).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ),
                    for (final font in customFonts)
                      ListTile(
                        title: Text(font.label, style: TextStyle(fontFamily: font.family)),
                        subtitle: Text(
                          'नमस्ते · SajiloDesign',
                          style: TextStyle(fontFamily: font.family, fontSize: 16),
                        ),
                        selected: el.fontFamily == font.family,
                        trailing: IconButton(
                          icon: const Icon(PhosphorIconsRegular.trash, size: 18),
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
                          ? Icon(PhosphorIconsRegular.caretRight,
                              size: 16, color: Theme.of(context).colorScheme.primary)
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

  Future<void> _editText(EditorElement el) async {
    final controller = TextEditingController(text: el.text);
    final result = await showDialog<String>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Edit text'),
        content: TextField(controller: controller, autofocus: true, maxLines: 3),
        actions: [
          TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')),
          FilledButton(onPressed: () => Navigator.pop(context, controller.text), child: const Text('Done')),
        ],
      ),
    );
    if (result != null) {
      el.text = result;
      _updateElement(el);
    }
  }

  Future<void> _pickBackground() async {
    final colors = <Color>[
      Colors.white, Colors.black, const Color(0xFFF5F5F5), const Color(0xFFFFF3E0),
      const Color(0xFFE8F5E9), const Color(0xFFE3F2FD), const Color(0xFFFCE4EC),
    ];
    final picked = await showModalBottomSheet<Color>(
      context: context,
      builder: (context) => Padding(
        padding: const EdgeInsets.all(16),
        child: Wrap(
          spacing: 12,
          runSpacing: 12,
          children: colors.map((c) => GestureDetector(
            onTap: () => Navigator.pop(context, c),
            child: Container(width: 40, height: 40, decoration: BoxDecoration(color: c, shape: BoxShape.circle, border: Border.all(color: Colors.grey))),
          )).toList(),
        ),
      ),
    );
    if (picked != null) {
      _mutate(() => _background = picked);
    }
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
                child: Text('Layers', style: Theme.of(context).textTheme.titleLarge),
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
                              icon: Icon(e.visible ? PhosphorIconsRegular.eye : PhosphorIconsRegular.eyeSlash),
                              onPressed: () {
                                e.visible = !e.visible;
                                _updateElement(e);
                                setModal(() {});
                              },
                            ),
                            IconButton(
                              icon: const Icon(PhosphorIconsRegular.trash),
                              onPressed: () {
                                _mutate(() {
                                  _draft = _draft.copyWith(elements: _elements.where((x) => x.id != e.id).toList());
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

  Widget _roundIcon(IconData icon, VoidCallback onTap, String tooltip) {
    return Padding(
      padding: const EdgeInsets.only(right: 6),
      child: Material(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        shape: const CircleBorder(),
        child: IconButton(icon: Icon(icon, size: 18), onPressed: onTap, tooltip: tooltip, padding: const EdgeInsets.all(8), constraints: const BoxConstraints()),
      ),
    );
  }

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
            Padding(padding: const EdgeInsets.all(16), child: Text('Templates', style: Theme.of(context).textTheme.titleLarge)),
            Expanded(
              child: ListView(
                children: [
                  for (final t in _editorTemplates)
                    ListTile(
                      leading: Container(width: 44, height: 44, decoration: BoxDecoration(color: t.background, borderRadius: BorderRadius.circular(8), border: Border.all(color: Colors.grey.shade300))),
                      title: Text(t.name),
                      onTap: () { Navigator.pop(context); _applyTemplate(t); },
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
              _sheetTile(PhosphorIconsRegular.shapes, shape.name, () { Navigator.pop(context); _addShape(shape); }),
            _sheetTile(PhosphorIconsRegular.textT, 'Text', () { Navigator.pop(context); _addText(); }),
            for (final e in ['😀', '🔥', '✨', '❤️', '⭐', '🎉', '📸', '🚀'])
              _sheetTile(null, e, () { Navigator.pop(context); _addEmoji(e); }, labelAsIcon: true),
          ],
        ),
      ),
    );
  }

  Widget _sheetTile(IconData? icon, String label, VoidCallback onTap, {bool labelAsIcon = false}) {
    return GestureDetector(
      onTap: onTap,
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Container(
            width: 56, height: 56,
            decoration: BoxDecoration(color: Colors.grey.shade100, borderRadius: BorderRadius.circular(12)),
            child: Center(
              child: labelAsIcon ? Text(label, style: const TextStyle(fontSize: 26)) : Icon(icon, size: 26),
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
            ListTile(leading: const Icon(PhosphorIconsRegular.camera), title: const Text('Take photo'), onTap: () { Navigator.pop(context); _addImage(ImageSource.camera); }),
            ListTile(leading: const Icon(PhosphorIconsRegular.images), title: const Text('Choose from gallery'), onTap: () { Navigator.pop(context); _addImage(ImageSource.gallery); }),
          ],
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
            Padding(padding: const EdgeInsets.all(16), child: Text('Uploads', style: Theme.of(context).textTheme.titleLarge)),
            Expanded(
              child: _uploads.isEmpty
                  ? const Center(child: Text('No uploads yet'))
                  : GridView.builder(
                      padding: const EdgeInsets.all(12),
                      gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 3, crossAxisSpacing: 8, mainAxisSpacing: 8),
                      itemCount: _uploads.length,
                      itemBuilder: (context, i) => GestureDetector(
                        onTap: () { Navigator.pop(context); _addImagePath(_uploads[i].path); },
                        child: ClipRRect(borderRadius: BorderRadius.circular(8), child: Image.file(_uploads[i], fit: BoxFit.cover)),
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
    return Scaffold(
      appBar: AppBar(
        title: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          mainAxisSize: MainAxisSize.min,
          children: [
            Text(_draft.title),
            Text(_draft.sizeLabel, style: Theme.of(context).textTheme.labelSmall),
          ],
        ),
        actions: [
          _roundIcon(PhosphorIconsRegular.arrowCounterClockwise, _undoAction, 'Undo'),
          _roundIcon(PhosphorIconsRegular.arrowClockwise, _redoAction, 'Redo'),
        ],
      ),
      body: LayoutBuilder(
        builder: (context, constraints) {
          final maxWidth = constraints.maxWidth - 32;
          final maxHeight = constraints.maxHeight - 150;
          final aspect = _draft.width / _draft.height;
          final canvasWidth = math.min(maxWidth, maxHeight * aspect);
          final canvasHeight = canvasWidth / aspect;
          final scale = canvasWidth / _draft.width;
          return Column(
            children: [
              Expanded(
                child: Center(
                  child: Container(
                    width: canvasWidth,
                    height: canvasHeight,
                    decoration: BoxDecoration(
                      color: _background,
                      borderRadius: BorderRadius.circular(8),
                      border: Border.all(color: theme.colorScheme.outlineVariant),
                      boxShadow: [BoxShadow(color: Colors.black.withValues(alpha: .1), blurRadius: 12)],
                    ),
                    child: ClipRRect(
                      borderRadius: BorderRadius.circular(8),
                      child: Stack(
                        children: [
                          for (final e in [..._elements]..sort((a, b) => a.zIndex.compareTo(b.zIndex)))
                            if (e.visible)
                              _ElementView(
                                element: e,
                                scale: scale,
                                selected: e.id == _selectedId,
                                canvasSize: Size(canvasWidth, canvasHeight),
                                onSelect: () => setState(() => _selectedId = e.id),
                                onChanged: (updated) => _updateElement(updated),
                                onEdit: () => _editText(e),
                                designSize: Size(_draft.width.toDouble(), _draft.height.toDouble()),
                              ),
                        ],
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
                  onFontSize: (v) {
                    _selected!.fontSize = v;
                    _updateElement(_selected!);
                  },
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
    required this.onEdit,
    required this.designSize,
  });

  final EditorElement element;
  final double scale;
  final bool selected;
  final Size canvasSize;
  final VoidCallback onSelect;
  final ValueChanged<EditorElement> onChanged;
  final VoidCallback onEdit;
  final Size designSize;

  @override
  State<_ElementView> createState() => _ElementViewState();
}

class _ElementViewState extends State<_ElementView> {
  @override
  Widget build(BuildContext context) {
    final e = widget.element;
    final s = widget.scale;
    final left = e.x * s;
    final top = e.y * s;
    final w = e.width * s;
    final h = e.height * s;
    return Positioned(
      left: left,
      top: top,
      child: GestureDetector(
        onTap: widget.onSelect,
        onDoubleTap: e.type == ElementType.text ? widget.onEdit : null,
        onPanStart: (_) => widget.onSelect(),
        onPanUpdate: (d) {
          if (e.locked) return;
          e.x += d.delta.dx / s;
          e.y += d.delta.dy / s;
          widget.onChanged(e);
        },
        child: Transform.rotate(
          angle: e.rotation,
          child: Opacity(
            opacity: e.opacity,
            child: Stack(
              clipBehavior: Clip.none,
              children: [
                _render(e, w, h),
                if (widget.selected && !e.locked) ...[
                  Positioned.fill(child: Container(decoration: BoxDecoration(border: Border.all(color: Colors.blue, width: 1.5)))),
                  _handle(Alignment.topLeft, (dx, dy) => _resize(e, s, dx, dy, topLeft: true), s),
                  _handle(Alignment.topRight, (dx, dy) => _resize(e, s, dx, dy, topRight: true), s),
                  _handle(Alignment.bottomLeft, (dx, dy) => _resize(e, s, dx, dy, bottomLeft: true), s),
                  _handle(Alignment.bottomRight, (dx, dy) => _resize(e, s, dx, dy, bottomRight: true), s),
                ],
              ],
            ),
          ),
        ),
      ),
    );
  }

  void _resize(EditorElement e, double s, double dx, double dy, {bool topLeft = false, bool topRight = false, bool bottomLeft = false, bool bottomRight = false}) {
    // handled via drag delta on handle
  }

  Widget _handle(Alignment align, void Function(double, double) onDrag, double s) {
    return Align(
      alignment: align,
      child: GestureDetector(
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
          widget.onChanged(e);
        },
        child: Container(
          width: 12,
          height: 12,
          decoration: BoxDecoration(color: Colors.white, border: Border.all(color: Colors.blue), shape: BoxShape.circle),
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
        return Container(
          width: w,
          height: h,
          alignment: Alignment.center,
          child: Text(
            e.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: e.fontSize * widget.scale,
              fontFamily: e.fontFamily,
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
          painter: _ShapePainter(e),
        );
      case ElementType.image:
        if (e.imagePath == null) return const SizedBox();
        return Image.file(File(e.imagePath!), width: w, height: h, fit: BoxFit.cover);
    }
  }
}

class _ShapePainter extends CustomPainter {
  _ShapePainter(this.e);
  final EditorElement e;
  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = e.color..style = PaintingStyle.fill;
    final stroke = Paint()
      ..color = e.strokeColor ?? Colors.transparent
      ..style = PaintingStyle.stroke
      ..strokeWidth = e.strokeWidth;
    switch (e.shape) {
      case ShapeType.rectangle:
        final r = Rect.fromLTWH(0, 0, size.width, size.height);
        canvas.drawRect(r, paint);
        if (e.strokeWidth > 0) {
          canvas.drawRect(r, stroke);
        }
        break;
      case ShapeType.circle:
        canvas.drawOval(Rect.fromLTWH(0, 0, size.width, size.height), paint);
        if (e.strokeWidth > 0) {
          canvas.drawOval(Rect.fromLTWH(0, 0, size.width, size.height), stroke);
        }
        break;
      case ShapeType.triangle:
        final path = Path()
          ..moveTo(size.width / 2, 0)
          ..lineTo(size.width, size.height)
          ..lineTo(0, size.height)
          ..close();
        canvas.drawPath(path, paint);
        if (e.strokeWidth > 0) {
          canvas.drawPath(path, stroke);
        }
        break;
      case ShapeType.line:
        canvas.drawLine(Offset(0, size.height / 2), Offset(size.width, size.height / 2),
            Paint()..color = e.color..strokeWidth = e.strokeWidth == 0 ? 4 : e.strokeWidth);
        break;
      case ShapeType.star:
        final path = _starPath(size);
        canvas.drawPath(path, paint);
        if (e.strokeWidth > 0) {
          canvas.drawPath(path, stroke);
        }
        break;
      default:
        canvas.drawRect(Rect.fromLTWH(0, 0, size.width, size.height), paint);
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
    required this.onFontSize,
    required this.onDuplicate,
    required this.onBringFront,
    required this.onSendBack,
    required this.onDelete,
  });

  final EditorElement element;
  final VoidCallback onColor;
  final VoidCallback onFont;
  final ValueChanged<double> onFontSize;
  final VoidCallback onDuplicate;
  final VoidCallback onBringFront;
  final VoidCallback onSendBack;
  final VoidCallback onDelete;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 4),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surfaceContainerHighest,
        border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            IconButton(onPressed: onColor, icon: const Icon(PhosphorIconsRegular.paintBrush), tooltip: 'Color', iconSize: 20),
            if (element.type == ElementType.text) ...[
              IconButton(onPressed: onFont, icon: const Icon(PhosphorIconsRegular.textAa), tooltip: 'Font', iconSize: 20),
              SizedBox(
                width: 120,
                child: Slider(
                  value: element.fontSize.clamp(8, 120),
                  min: 8,
                  max: 120,
                  onChanged: onFontSize,
                ),
              ),
            ],
            IconButton(onPressed: onDuplicate, icon: const Icon(PhosphorIconsRegular.copy), tooltip: 'Duplicate', iconSize: 20),
            IconButton(onPressed: onBringFront, icon: const Icon(PhosphorIconsRegular.selectionForeground), tooltip: 'Bring to front', iconSize: 20),
            IconButton(onPressed: onSendBack, icon: const Icon(PhosphorIconsRegular.selectionBackground), tooltip: 'Send to back', iconSize: 20),
            IconButton(onPressed: onDelete, icon: const Icon(PhosphorIconsRegular.trash), tooltip: 'Delete', iconSize: 20),
          ],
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
        color: theme.cardTheme.color ?? theme.colorScheme.surface,
        border: Border(top: BorderSide(color: theme.colorScheme.outlineVariant)),
      ),
      child: SafeArea(
        top: false,
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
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
  const _BottomTool({required this.icon, required this.label, required this.selected, required this.onTap});

  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final color = selected ? Theme.of(context).colorScheme.primary : Theme.of(context).colorScheme.onSurfaceVariant;
    return InkWell(
      onTap: onTap,
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 4),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 24, color: color),
            const SizedBox(height: 2),
            Text(label, style: TextStyle(fontSize: 10, color: color, fontWeight: selected ? FontWeight.w600 : FontWeight.w400)),
          ],
        ),
      ),
    );
  }
}
