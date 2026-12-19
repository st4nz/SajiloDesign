import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:path_provider/path_provider.dart';

import '../icons/phosphor_icons.dart';
import '../models/draft.dart';
import '../models/editor_element.dart';
import '../services/draft_store.dart';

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

  @override
  void initState() {
    super.initState();
    _draft = widget.draft;
    _background = _draft.backgroundColor;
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
    final updated = _draft.copyWith(elements: _elements, backgroundColor: _background);
    _draft = updated;
    final all = await DraftStore.load();
    final idx = all.indexWhere((d) => d.id == _draft.id);
    if (idx >= 0) {
      all[idx] = _draft;
    } else {
      all.insert(0, _draft);
    }
    await DraftStore.save(all);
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

  String _newId() => DateTime.now().microsecondsSinceEpoch.toString();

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

  Future<void> _addImage() async {
    final picked = await _picker.pickImage(source: ImageSource.gallery);
    if (picked == null) return;
    final dir = await getApplicationDocumentsDirectory();
    final folder = Directory('${dir.path}/designs/${_draft.id}');
    await folder.create(recursive: true);
    final dest = File('${folder.path}/${_newId()}.png');
    await File(picked.path).copy(dest.path);
    final w = _draft.width.toDouble();
    final h = _draft.height.toDouble();
    _addElement(EditorElement(
      id: _newId(),
      type: ElementType.image,
      x: w * 0.2,
      y: h * 0.2,
      width: w * 0.6,
      height: h * 0.4,
      imagePath: dest.path,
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
                              icon: Icon(e.visible ? Icons.visibility : Icons.visibility_off),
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
        ElementType.text => Icons.text_fields,
        ElementType.image => PhosphorIconsRegular.image,
        ElementType.shape => PhosphorIconsRegular.square,
      };

  String _labelFor(EditorElement e) => switch (e.type) {
        ElementType.text => e.text.isEmpty ? 'Text' : e.text,
        ElementType.image => 'Image',
        ElementType.shape => e.shape?.name ?? 'Shape',
      };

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
          IconButton(icon: const Icon(Icons.undo), onPressed: _undoAction, tooltip: 'Undo'),
          IconButton(icon: const Icon(Icons.redo), onPressed: _redoAction, tooltip: 'Redo'),
          IconButton(icon: const Icon(Icons.layers), onPressed: _showLayersSheet, tooltip: 'Layers'),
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
              _Toolbar(
                onText: _addText,
                onShape: (s) => _addShape(s),
                onImage: _addImage,
                onBackground: _pickBackground,
                selected: _selected,
                onDelete: _deleteSelected,
                onDuplicate: _duplicateSelected,
                onBringFront: _bringFront,
                onSendBack: _sendBack,
                onColor: () => _selected != null ? _pickColor(_selected!) : null,
                onFontSize: (v) {
                  if (_selected == null || _selected!.type != ElementType.text) return;
                  _selected!.fontSize = v;
                  _updateElement(_selected!);
                },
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
        return Container(
          width: w,
          height: h,
          alignment: Alignment.center,
          child: Text(
            e.text,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: e.fontSize * widget.scale,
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

class _Toolbar extends StatelessWidget {
  const _Toolbar({
    required this.onText,
    required this.onShape,
    required this.onImage,
    required this.onBackground,
    required this.selected,
    required this.onDelete,
    required this.onDuplicate,
    required this.onBringFront,
    required this.onSendBack,
    required this.onColor,
    required this.onFontSize,
  });

  final VoidCallback onText;
  final ValueChanged<ShapeType> onShape;
  final VoidCallback onImage;
  final VoidCallback onBackground;
  final EditorElement? selected;
  final VoidCallback onDelete;
  final VoidCallback onDuplicate;
  final VoidCallback onBringFront;
  final VoidCallback onSendBack;
  final VoidCallback onColor;
  final ValueChanged<double> onFontSize;

  @override
  Widget build(BuildContext context) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 8),
      decoration: BoxDecoration(
        color: Theme.of(context).colorScheme.surface,
        border: Border(top: BorderSide(color: Theme.of(context).colorScheme.outlineVariant)),
      ),
      child: SingleChildScrollView(
        scrollDirection: Axis.horizontal,
        child: Row(
          children: [
            _btn(Icons.text_fields, 'Text', onText),
            _shapeMenu(context),
            _btn(PhosphorIconsRegular.image, 'Image', onImage),
            _btn(Icons.palette, 'BG', onBackground),
            const SizedBox(width: 8),
            if (selected != null) ...[
              _btn(Icons.brush, 'Color', onColor),
              if (selected!.type == ElementType.text)
                SizedBox(
                  width: 120,
                  child: Slider(
                    value: selected!.fontSize.clamp(8, 120),
                    min: 8,
                    max: 120,
                    onChanged: onFontSize,
                  ),
                ),
              _btn(Icons.copy, 'Dup', onDuplicate),
              _btn(Icons.flip_to_front, 'Front', onBringFront),
              _btn(Icons.flip_to_back, 'Back', onSendBack),
              _btn(PhosphorIconsRegular.trash, 'Del', onDelete),
            ],
          ],
        ),
      ),
    );
  }

  Widget _btn(IconData icon, String label, VoidCallback onTap) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(onPressed: onTap, icon: Icon(icon), iconSize: 22),
          Text(label, style: const TextStyle(fontSize: 10)),
        ],
      ),
    );
  }

  Widget _shapeMenu(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: PopupMenuButton<ShapeType>(
        icon: const Icon(PhosphorIconsRegular.square),
        tooltip: 'Shape',
        onSelected: onShape,
        itemBuilder: (context) => const [
          PopupMenuItem(value: ShapeType.rectangle, child: Text('Rectangle')),
          PopupMenuItem(value: ShapeType.circle, child: Text('Circle')),
          PopupMenuItem(value: ShapeType.triangle, child: Text('Triangle')),
          PopupMenuItem(value: ShapeType.line, child: Text('Line')),
          PopupMenuItem(value: ShapeType.star, child: Text('Star')),
        ],
      ),
    );
  }
}
