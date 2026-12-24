import 'dart:io';

import 'package:flutter/material.dart';

import '../../icons/phosphor_icons.dart';
import '../../widgets/element_image.dart';
import '../../widgets/empty_state_view.dart';

/// Editor photo-library sheet: search, upload, camera tile, and every saved
/// upload in a grid. Tapping an upload closes the sheet and hands its path
/// back through [onAdd].
class UploadsSheet extends StatefulWidget {
  const UploadsSheet({
    super.key,
    required this.uploads,
    required this.onAdd,
    required this.onPickFile,
    required this.onTakePhoto,
  });

  /// Files already stored in the app's uploads folder.
  final List<File> uploads;

  /// Called with the chosen file path, after the sheet closes.
  final ValueChanged<String> onAdd;

  /// Opens the gallery and stores the picked image; returns its path.
  final Future<String?> Function() onPickFile;

  /// Opens the camera and stores the shot; returns its path.
  final Future<String?> Function() onTakePhoto;

  @override
  State<UploadsSheet> createState() => _UploadsSheetState();
}

class _UploadsSheetState extends State<UploadsSheet> {
  final _query = TextEditingController();
  late final List<File> _uploads = [...widget.uploads];

  @override
  void dispose() {
    _query.dispose();
    super.dispose();
  }

  String get _q => _query.text.trim().toLowerCase();

  List<File> get _filtered => _q.isEmpty
      ? _uploads
      : _uploads
            .where((f) => f.path.split('/').last.toLowerCase().contains(_q))
            .toList();

  Future<void> _upload() async {
    final path = await widget.onPickFile();
    if (path == null || !mounted) return;
    setState(() => _uploads.insert(0, File(path)));
  }

  /// First tile of the grid: shoot a photo and drop it on the canvas.
  Widget _cameraTile() {
    return GestureDetector(
      onTap: () async {
        final path = await widget.onTakePhoto();
        if (path == null || !mounted) return;
        Navigator.of(context).pop();
        widget.onAdd(path);
      },
      child: Container(
        decoration: BoxDecoration(
          color: const Color(0xFFF3F4F6),
          borderRadius: BorderRadius.circular(8),
        ),
        child: const Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(PhosphorIconsRegular.camera, size: 24),
            SizedBox(height: 4),
            Text(
              'Camera',
              style: TextStyle(fontSize: 11, fontWeight: FontWeight.w600),
            ),
          ],
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final uploads = _filtered;
    final q = _q;
    return ConstrainedBox(
      constraints: BoxConstraints(
        maxHeight: MediaQuery.of(context).size.height * 0.6,
      ),
      child: Padding(
        // Keep the sheet content above the keyboard while searching.
        padding: EdgeInsets.only(
          bottom: MediaQuery.of(context).viewInsets.bottom,
        ),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 0),
              child: TextField(
                controller: _query,
                onChanged: (_) => setState(() {}),
                decoration: const InputDecoration(
                  hintText: 'Search uploads…',
                  isDense: true,
                  prefixIcon: Icon(
                    PhosphorIconsRegular.magnifyingGlass,
                    size: 18,
                  ),
                ),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(16, 10, 16, 6),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: _upload,
                  icon: const Icon(PhosphorIconsRegular.uploadSimple, size: 18),
                  label: const Text('Upload files'),
                ),
              ),
            ),
            Flexible(
              child: uploads.isEmpty && q.isNotEmpty
                  ? EmptyStateView(
                      imageAsset: 'assets/empty/search.png',
                      title: 'No uploads match "${_query.text}"',
                      compact: true,
                    )
                  : Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Flexible(
                          child: GridView.builder(
                            shrinkWrap: true,
                            padding: const EdgeInsets.all(16),
                            gridDelegate:
                                const SliverGridDelegateWithFixedCrossAxisCount(
                                  crossAxisCount: 3,
                                  crossAxisSpacing: 8,
                                  mainAxisSpacing: 8,
                                ),
                            // Canva-style: the camera is the first tile.
                            itemCount: uploads.length + (q.isEmpty ? 1 : 0),
                            itemBuilder: (context, i) {
                              final index = q.isEmpty ? i - 1 : i;
                              if (index < 0) return _cameraTile();
                              return GestureDetector(
                                onTap: () {
                                  Navigator.pop(context);
                                  widget.onAdd(uploads[index].path);
                                },
                                child: ClipRRect(
                                  borderRadius: BorderRadius.circular(8),
                                  child: ElementImage(
                                    path: uploads[index].path,
                                    fit: BoxFit.cover,
                                    cacheWidth: 300,
                                  ),
                                ),
                              );
                            },
                          ),
                        ),
                        if (uploads.isEmpty)
                          const EmptyStateView(
                            imageAsset: 'assets/empty/uploads.png',
                            title: 'No uploads yet',
                            compact: true,
                          ),
                      ],
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
