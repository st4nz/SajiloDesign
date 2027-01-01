import 'dart:io';
import 'dart:math' as math;

import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:image_picker/image_picker.dart';
import 'package:liquid_glass_widgets/liquid_glass_widgets.dart';
import 'package:path_provider/path_provider.dart';
import 'package:photo_manager/photo_manager.dart';
import 'package:tabler_icons_plus/tabler_icons_plus.dart';

import 'glass_surface.dart';


/// Selected photo or video returned from [CameraRollSheet].
class CameraRollSelection {
  const CameraRollSelection({
    required this.path,
    this.width = 1080,
    this.height = 1080,
    this.title = 'Photo design',
    this.isVideo = false,
    this.durationMs = 0,
  });

  final String path;
  final int width;
  final int height;
  final String title;
  final bool isVideo;
  final int durationMs;
}

/// Custom Canva-style Camera roll modal sheet shared by the bottom bar `+`
/// button and the editor's Camera roll tool.
class CameraRollSheet extends StatefulWidget {
  const CameraRollSheet({super.key, this.allowVideo = false});

  final bool allowVideo;

  /// Opens the Camera roll sheet and returns the chosen local photo (or video
  /// when [allowVideo] is true), or null when dismissed.
  static Future<CameraRollSelection?> show(
    BuildContext context, {
    bool allowVideo = false,
  }) {
    return showModalBottomSheet<CameraRollSelection>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      backgroundColor: Theme.of(context).colorScheme.surfaceContainer,
      showDragHandle: false,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(
          top: Radius.circular(kAppSheetTopRadius),
        ),
      ),
      builder: (_) => FractionallySizedBox(
        heightFactor: 0.94,
        child: CameraRollSheet(allowVideo: allowVideo),
      ),
    );
  }

  /// Captures a photo directly with the camera and stores a local copy using
  /// the same uploads helper as [show].
  static Future<CameraRollSelection?> pickFromCamera(
    BuildContext context,
  ) async {
    try {
      final picked = await ImagePicker().pickImage(source: ImageSource.camera);
      if (picked == null) return null;
      if (kIsWeb) {
        return CameraRollSelection(
          path: picked.path,
          title: _cleanTitle(picked.name),
        );
      }
      final bytes = await picked.readAsBytes();
      final name = picked.name.isNotEmpty ? picked.name : picked.path;
      final localPath = await _saveLocalCopy(bytes, name);
      return CameraRollSelection(path: localPath, title: _cleanTitle(name));
    } catch (e) {
      if (context.mounted) {
        await GlassDialog.show<void>(
          context: context,
          title: 'Could not open camera',
          message: '$e',
          actions: [
            GlassDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      }
      return null;
    }
  }

  static const _videoExts = {'mp4', 'mov', 'm4v', 'webm', 'mkv'};
  static const _imageExts = {'jpg', 'jpeg', 'png', 'webp', 'gif'};

  static Future<File> _uploadsDest(
    String originalName, {
    required Set<String> allowedExts,
    required String defaultExt,
    required String fallbackStem,
  }) async {
    final base = await getApplicationDocumentsDirectory();
    final dir = Directory('${base.path}/uploads');
    if (!await dir.exists()) await dir.create(recursive: true);
    final dot = originalName.lastIndexOf('.');
    final rawExt = dot >= 0
        ? originalName.substring(dot + 1).toLowerCase()
        : '';
    final ext = allowedExts.contains(rawExt) ? rawExt : defaultExt;
    final stem = (dot >= 0 ? originalName.substring(0, dot) : originalName)
        .replaceAll(RegExp(r'[^A-Za-z0-9_-]+'), '_')
        .replaceAll(RegExp(r'^_+|_+$'), '');
    final suffix = stem.isEmpty
        ? fallbackStem
        : stem.substring(0, math.min(stem.length, 40));
    return File(
      '${dir.path}/${DateTime.now().microsecondsSinceEpoch}_$suffix.$ext',
    );
  }

  static Future<String> _copyVideoLocally(
    String sourcePath,
    String originalName,
  ) async {
    final dest = await _uploadsDest(
      originalName,
      allowedExts: _videoExts,
      defaultExt: 'mp4',
      fallbackStem: 'video',
    );
    await File(sourcePath).copy(dest.path);
    return dest.path;
  }

  /// Picks a local video clip and copies it into `uploads/` on mobile so
  /// drafts stay offline-readable.
  static Future<CameraRollSelection?> pickVideo(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickVideo(source: ImageSource.gallery);
      if (picked == null) return null;
      final name = picked.name.isNotEmpty ? picked.name : picked.path;
      if (kIsWeb) {
        return CameraRollSelection(
          path: picked.path,
          title: _cleanTitle(name),
          isVideo: true,
        );
      }
      final localPath = await _copyVideoLocally(picked.path, name);
      return CameraRollSelection(
        path: localPath,
        title: _cleanTitle(name),
        isVideo: true,
      );
    } catch (e) {
      if (context.mounted) {
        await GlassDialog.show<void>(
          context: context,
          title: 'Could not open video',
          message: '$e',
          actions: [
            GlassDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      }
      return null;
    }
  }

  /// Picks a local photo or video from the system media picker and stores a
  /// copy in `uploads/` on mobile so drafts stay offline-readable.
  static Future<CameraRollSelection?> pickMedia(BuildContext context) async {
    try {
      final picked = await ImagePicker().pickMedia();
      if (picked == null) return null;
      final name = picked.name.isNotEmpty ? picked.name : picked.path;
      final dot = name.lastIndexOf('.');
      final ext = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
      final isVideo =
          (picked.mimeType?.startsWith('video/') ?? false) ||
          _videoExts.contains(ext);
      if (kIsWeb) {
        return CameraRollSelection(
          path: picked.path,
          title: _cleanTitle(name),
          isVideo: isVideo,
        );
      }
      final String localPath;
      if (isVideo) {
        localPath = await _copyVideoLocally(picked.path, name);
      } else {
        final bytes = await picked.readAsBytes();
        localPath = await _saveLocalCopy(bytes, name);
      }
      return CameraRollSelection(
        path: localPath,
        title: _cleanTitle(name),
        isVideo: isVideo,
      );
    } catch (e) {
      if (context.mounted) {
        await GlassDialog.show<void>(
          context: context,
          title: 'Could not open media',
          message: '$e',
          actions: [
            GlassDialogAction(
              label: 'OK',
              isPrimary: true,
              onPressed: () => Navigator.of(context).pop(),
            ),
          ],
        );
      }
      return null;
    }
  }

  static Future<String> _saveLocalCopy(
    Uint8List bytes,
    String originalName,
  ) async {
    final dest = await _uploadsDest(
      originalName,
      allowedExts: _imageExts,
      defaultExt: 'jpg',
      fallbackStem: 'photo',
    );
    await dest.writeAsBytes(bytes, flush: true);
    return dest.path;
  }

  static String _cleanTitle(String raw) {
    final dot = raw.lastIndexOf('.');
    final stem = (dot >= 0 ? raw.substring(0, dot) : raw).trim();
    return stem.isEmpty ? 'Photo design' : stem;
  }

  @override
  State<CameraRollSheet> createState() => _CameraRollSheetState();
}

class _CameraRollSheetState extends State<CameraRollSheet> {
  final _picker = ImagePicker();
  final _scrollCtrl = ScrollController();
  final _thumbCache = <String, Uint8List?>{};

  List<AssetPathEntity> _albums = const [];
  AssetPathEntity? _selectedAlbum;
  List<AssetEntity> _assets = const [];
  int _page = 0;
  bool _hasMore = true;
  bool _loading = true;
  bool _loadingMore = false;
  bool _permissionDenied = false;
  bool _busySelecting = false;

  static const _pageSize = 60;

  @override
  void initState() {
    super.initState();
    _scrollCtrl.addListener(_onScroll);
    _initGallery();
  }

  @override
  void dispose() {
    _scrollCtrl.removeListener(_onScroll);
    _scrollCtrl.dispose();
    super.dispose();
  }

  void _onScroll() {
    if (_loadingMore || !_hasMore || _selectedAlbum == null) return;
    if (_scrollCtrl.position.pixels >=
        _scrollCtrl.position.maxScrollExtent - 500) {
      _loadNextPage();
    }
  }

  bool get _supportsNativeGallery =>
      !kIsWeb && (Platform.isAndroid || Platform.isIOS);

  Future<void> _initGallery() async {
    if (!_supportsNativeGallery) {
      if (mounted) setState(() => _loading = false);
      return;
    }
    try {
      final reqType = widget.allowVideo ? RequestType.common : RequestType.image;
      final perm = await PhotoManager.requestPermissionExtend(
        requestOption: PermissionRequestOption(
          androidPermission: AndroidPermission(
            type: reqType,
            mediaLocation: false,
          ),
        ),
      );
      if (!mounted) return;
      if (!perm.hasAccess) {
        setState(() {
          _permissionDenied = true;
          _loading = false;
        });
        return;
      }
      final albums = await PhotoManager.getAssetPathList(
        type: reqType,
        filterOption: FilterOptionGroup(
          orders: const [
            OrderOption(type: OrderOptionType.createDate, asc: false),
          ],
        ),
      );
      if (!mounted) return;
      final initial = albums.isNotEmpty ? albums.first : null;
      setState(() {
        _albums = albums;
        _selectedAlbum = initial;
        _permissionDenied = false;
      });
      if (initial != null) {
        await _selectAlbum(initial);
      } else {
        setState(() => _loading = false);
      }
    } catch (_) {
      if (mounted) setState(() => _loading = false);
    }
  }

  Future<void> _selectAlbum(AssetPathEntity album) async {
    setState(() {
      _selectedAlbum = album;
      _assets = const [];
      _page = 0;
      _hasMore = true;
      _loading = true;
    });
    await _loadNextPage(reset: true);
  }

  Future<void> _loadNextPage({bool reset = false}) async {
    final album = _selectedAlbum;
    if (album == null) return;
    if (!reset) _loadingMore = true;
    try {
      final items = await album.getAssetListPaged(page: _page, size: _pageSize);
      if (!mounted || _selectedAlbum?.id != album.id) return;
      setState(() {
        _assets = reset ? items : [..._assets, ...items];
        _page += 1;
        _hasMore = items.length == _pageSize;
        _loading = false;
        _loadingMore = false;
      });
    } catch (_) {
      if (mounted && _selectedAlbum?.id == album.id) {
        setState(() {
          _loading = false;
          _loadingMore = false;
        });
      }
    }
  }

  Future<void> _pickAsset(AssetEntity asset) async {
    if (_busySelecting) return;
    setState(() => _busySelecting = true);
    try {
      final file = await asset.originFile ?? await asset.file;
      if (file == null) return;
      final name = asset.title ?? file.uri.pathSegments.last;
      final isVideo = asset.type == AssetType.video;
      final String localPath;
      if (isVideo) {
        localPath = await CameraRollSheet._copyVideoLocally(file.path, name);
      } else {
        final bytes = await file.readAsBytes();
        localPath = await CameraRollSheet._saveLocalCopy(bytes, name);
      }
      if (!mounted) return;
      final w = asset.width > 0 ? asset.width : 1080;
      final h = asset.height > 0 ? asset.height : 1080;
      Navigator.of(context).pop(
        CameraRollSelection(
          path: localPath,
          width: w,
          height: h,
          title: CameraRollSheet._cleanTitle(name),
          isVideo: isVideo,
          durationMs: isVideo ? asset.duration * 1000 : 0,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Could not open photo',
        message: '$e',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) setState(() => _busySelecting = false);
    }
  }

  Future<void> _pickWithImagePicker(ImageSource source) async {
    if (_busySelecting) return;
    setState(() => _busySelecting = true);
    try {
      final XFile? picked = (source == ImageSource.gallery && widget.allowVideo)
          ? await _picker.pickMedia()
          : await _picker.pickImage(source: source);
      if (picked == null || !mounted) return;
      final name = picked.name.isNotEmpty ? picked.name : picked.path;
      final dot = name.lastIndexOf('.');
      final ext = dot >= 0 ? name.substring(dot + 1).toLowerCase() : '';
      final isVideo = widget.allowVideo &&
          ((picked.mimeType?.startsWith('video/') ?? false) ||
              CameraRollSheet._videoExts.contains(ext));
      if (kIsWeb) {
        Navigator.of(context).pop(
          CameraRollSelection(
            path: picked.path,
            title: CameraRollSheet._cleanTitle(name),
            isVideo: isVideo,
          ),
        );
        return;
      }
      final String localPath;
      if (isVideo) {
        localPath = await CameraRollSheet._copyVideoLocally(picked.path, name);
      } else {
        final bytes = await picked.readAsBytes();
        localPath = await CameraRollSheet._saveLocalCopy(bytes, name);
      }
      if (!mounted) return;
      Navigator.of(context).pop(
        CameraRollSelection(
          path: localPath,
          title: CameraRollSheet._cleanTitle(name),
          isVideo: isVideo,
        ),
      );
    } catch (e) {
      if (!mounted) return;
      await GlassDialog.show<void>(
        context: context,
        title: 'Could not open media',
        message: '$e',
        actions: [
          GlassDialogAction(
            label: 'OK',
            isPrimary: true,
            onPressed: () => Navigator.of(context).pop(),
          ),
        ],
      );
    } finally {
      if (mounted) setState(() => _busySelecting = false);
    }
  }

  Future<void> _showAlbumPicker() async {
    if (_albums.isEmpty) return;
    final theme = Theme.of(context);
    final chosen = await showAppSheet<AssetPathEntity>(
      context: context,
      detents: const {GlassSheetDetent.fitted},
      surfaceStyle: GlassSurfaceStyle.solid,
      builder: (sheetCtx) => Material(
        type: MaterialType.transparency,
        child: SafeArea(
          top: false,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: MediaQuery.of(context).size.height * 0.6,
            ),
            child: ListView(
              shrinkWrap: true,
              padding: const EdgeInsets.fromLTRB(8, 8, 8, 16),
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
                  child: Text(
                    'Select album',
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                for (final album in _albums)
                  _AlbumOptionRow(
                    album: album,
                    selected: album.id == _selectedAlbum?.id,
                    allowVideo: widget.allowVideo,
                    onTap: () => Navigator.of(sheetCtx).pop(album),
                  ),
              ],
            ),
          ),
        ),
      ),
    );
    if (chosen != null && chosen.id != _selectedAlbum?.id) {
      await _selectAlbum(chosen);
    }
  }

  String get _albumLabel {
    final name = _selectedAlbum?.name.trim() ?? '';
    if (name.isEmpty || name.toLowerCase() == 'recent') return 'Recents';
    return name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final ink = theme.colorScheme.onSurface;
    final showWebGalleryTile = !_supportsNativeGallery || _permissionDenied;

    final scheme = theme.colorScheme;
    return Material(
      color: scheme.surfaceContainer,
      borderRadius: const BorderRadius.vertical(
        top: Radius.circular(kAppSheetTopRadius),
      ),
      clipBehavior: Clip.antiAlias,
      child: Column(
        children: [
          // Drag handle pill.
          const SizedBox(height: 10),
          Container(
            width: 38,
            height: 4,
            decoration: BoxDecoration(
              color: scheme.outlineVariant,
              borderRadius: BorderRadius.circular(999),
            ),
          ),
          const SizedBox(height: 6),

          // Centered header: back arrow left, "Camera roll" dead-center.
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 8),
            child: Row(
              children: [
                IconButton(
                  tooltip: 'Close',
                  onPressed: () => Navigator.of(context).pop(),
                  icon: Icon(TablerIcons.arrowLeft, color: ink, size: 24),
                ),
                Expanded(
                  child: Text(
                    'Camera roll',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge?.copyWith(
                      color: ink,
                      fontWeight: FontWeight.w700,
                      letterSpacing: -0.3,
                    ),
                  ),
                ),
                const SizedBox(width: 48),
              ],
            ),
          ),
          const SizedBox(height: 10),

          // Full-width outlined album selector dropdown ("Recents" v).
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 14),
            child: InkWell(
              onTap: _albums.length > 1 ? _showAlbumPicker : null,
              borderRadius: BorderRadius.circular(14),
              child: Container(
                height: 50,
                padding: const EdgeInsets.symmetric(horizontal: 16),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainer,
                  borderRadius: BorderRadius.circular(14),
                  border: Border.all(color: scheme.outlineVariant, width: 1),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        _albumLabel,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: theme.textTheme.bodyLarge?.copyWith(
                          color: ink,
                          fontWeight: FontWeight.w500,
                        ),
                      ),
                    ),
                    Icon(
                      TablerIcons.chevronDown,
                      size: 24,
                      color: ink,
                    ),
                  ],
                ),
              ),
            ),
          ),
          const SizedBox(height: 14),

          if (_permissionDenied)
            Padding(
              padding: const EdgeInsets.fromLTRB(14, 0, 14, 12),
              child: Container(
                padding: const EdgeInsets.symmetric(
                  horizontal: 14,
                  vertical: 12,
                ),
                decoration: BoxDecoration(
                  color: scheme.surfaceContainerHighest,
                  borderRadius: BorderRadius.circular(14),
                ),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'Allow photo access to browse your gallery here.',
                        style: theme.textTheme.bodySmall?.copyWith(color: ink),
                      ),
                    ),
                    TextButton(
                      onPressed: () async {
                        await PhotoManager.openSetting();
                        if (mounted) await _initGallery();
                      },
                      child: const Text('Allow'),
                    ),
                  ],
                ),
              ),
            ),

          // 3-column photo grid with Camera as the first tile.
          Expanded(
            child: _loading
                ? const Center(child: CircularProgressIndicator())
                : GridView.builder(
                    controller: _scrollCtrl,
                    physics: const BouncingScrollPhysics(
                      parent: AlwaysScrollableScrollPhysics(),
                    ),
                    padding: const EdgeInsets.fromLTRB(14, 0, 14, 24),
                    gridDelegate:
                        const SliverGridDelegateWithFixedCrossAxisCount(
                          crossAxisCount: 3,
                          crossAxisSpacing: 8,
                          mainAxisSpacing: 8,
                          childAspectRatio: 0.92,
                        ),
                    itemCount: 1 + (showWebGalleryTile ? 1 : _assets.length),
                    itemBuilder: (context, index) {
                      if (index == 0) {
                        return _ActionTile(
                          icon: TablerIcons.camera,
                          label: 'Camera',
                          onTap: () => _pickWithImagePicker(ImageSource.camera),
                        );
                      }
                      if (showWebGalleryTile) {
                        return _ActionTile(
                          icon: TablerIcons.libraryPhoto,
                          label: 'Gallery',
                          onTap: () =>
                              _pickWithImagePicker(ImageSource.gallery),
                        );
                      }
                      final asset = _assets[index - 1];
                      return _AssetThumbTile(
                        asset: asset,
                        cachedBytes: _thumbCache[asset.id],
                        onLoaded: (bytes) {
                          if (_thumbCache.length >= 150 &&
                              !_thumbCache.containsKey(asset.id)) {
                            _thumbCache.remove(_thumbCache.keys.first);
                          }
                          _thumbCache[asset.id] = bytes;
                        },
                        onTap: () => _pickAsset(asset),
                      );
                    },
                  ),
          ),
        ],
      ),
    );
  }
}

class _ActionTile extends StatelessWidget {
  const _ActionTile({
    required this.icon,
    required this.label,
    required this.onTap,
  });

  final IconData icon;
  final String label;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final scheme = theme.colorScheme;
    final ink = scheme.onSurface;
    return Material(
      color: scheme.surfaceContainerHighest,
      borderRadius: BorderRadius.circular(10),
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(10),
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            Icon(icon, size: 28, color: ink),
            const SizedBox(height: 6),
            Text(
              label,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: ink,
                fontWeight: FontWeight.w500,
              ),
            ),
          ],
        ),
      ),
    );
  }
}

class _AssetThumbTile extends StatefulWidget {
  const _AssetThumbTile({
    required this.asset,
    required this.cachedBytes,
    required this.onLoaded,
    required this.onTap,
  });

  final AssetEntity asset;
  final Uint8List? cachedBytes;
  final ValueChanged<Uint8List?> onLoaded;
  final VoidCallback onTap;

  @override
  State<_AssetThumbTile> createState() => _AssetThumbTileState();
}

class _AssetThumbTileState extends State<_AssetThumbTile> {
  late Uint8List? _bytes = widget.cachedBytes;

  @override
  void initState() {
    super.initState();
    if (_bytes == null) _fetch();
  }

  Future<void> _fetch() async {
    try {
      final data = await widget.asset.thumbnailDataWithSize(
        const ThumbnailSize.square(320),
      );
      widget.onLoaded(data);
      if (mounted) setState(() => _bytes = data);
    } catch (_) {
      // Leave subtle gray placeholder if one thumbnail cannot decode.
    }
  }

  @override
  Widget build(BuildContext context) {
    final bytes = _bytes;
    final isVideo = widget.asset.type == AssetType.video;
    final dur = widget.asset.duration;
    final durLabel = '${dur ~/ 60}:${(dur % 60).toString().padLeft(2, '0')}';
    return GestureDetector(
      onTap: widget.onTap,
      child: ClipRRect(
        borderRadius: BorderRadius.circular(10),
        child: Container(
          color: Theme.of(context).colorScheme.surfaceContainerHighest,
          child: Stack(
            fit: StackFit.expand,
            children: [
              if (bytes != null)
                Image.memory(bytes, fit: BoxFit.cover, gaplessPlayback: true),
              if (isVideo)
                Positioned(
                  right: 6,
                  bottom: 6,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 5,
                      vertical: 2,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.68),
                      borderRadius: BorderRadius.circular(5),
                    ),
                    child: Text(
                      durLabel,
                      style: const TextStyle(
                        fontFamily: 'Poppins',
                        fontSize: 10,
                        fontWeight: FontWeight.w600,
                        color: Colors.white,
                      ),
                    ),
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _AlbumOptionRow extends StatefulWidget {
  const _AlbumOptionRow({
    required this.album,
    required this.selected,
    required this.onTap,
    this.allowVideo = false,
  });

  final AssetPathEntity album;
  final bool selected;
  final VoidCallback onTap;
  final bool allowVideo;

  @override
  State<_AlbumOptionRow> createState() => _AlbumOptionRowState();
}

class _AlbumOptionRowState extends State<_AlbumOptionRow> {
  int? _count;

  @override
  void initState() {
    super.initState();
    widget.album.assetCountAsync.then((c) {
      if (mounted) setState(() => _count = c);
    });
  }

  @override
  Widget build(BuildContext context) {
    final name = widget.album.name.trim().toLowerCase() == 'recent'
        ? 'Recents'
        : widget.album.name;
    return GlassListTile(
      title: Text(name),
      subtitle: _count != null
          ? Text('$_count ${widget.allowVideo ? 'items' : 'photos'}')
          : null,
      trailing: widget.selected ? const Icon(TablerIcons.check) : null,
      onTap: widget.onTap,
    );
  }
}
