import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../l10n/app_strings.dart';
import '../services/gallery_receipt_service.dart';

/// Instagram-style in-app gallery photo picker powered by `photo_manager`.
/// Supports single-pick ([show]), cross-album multi-select ([showMulti] up to 100 photos),
/// and long-press fullscreen preview on any thumbnail.
class GalleryPickerSheet extends StatefulWidget {
  final bool multiSelect;
  final int maxSelection;

  const GalleryPickerSheet({
    super.key,
    this.multiSelect = false,
    this.maxSelection = 100,
  });

  static Future<AssetEntity?> show(BuildContext context) {
    return showModalBottomSheet<AssetEntity>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => const GalleryPickerSheet(multiSelect: false),
    );
  }

  static Future<List<AssetEntity>> showMulti(
    BuildContext context, {
    int maxSelection = 100,
  }) async {
    final result = await showModalBottomSheet<List<AssetEntity>>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (_) => GalleryPickerSheet(
        multiSelect: true,
        maxSelection: maxSelection,
      ),
    );
    return result ?? const [];
  }

  @override
  State<GalleryPickerSheet> createState() => _GalleryPickerSheetState();
}

class _GalleryPickerSheetState extends State<GalleryPickerSheet> {
  final _galleryService = GalleryReceiptService();

  List<GalleryAlbumInfo> _albums = const [];
  GalleryAlbumInfo? _selectedAlbum;
  final _assets = <AssetEntity>[];
  final _selectedAssets = <AssetEntity>[];

  bool _isLoading = true;
  bool _isLoadingMore = false;
  bool _hasMore = true;
  bool _permissionDenied = false;
  bool _isLimitedAccess = false;
  bool _showAlbumList = false;
  int _page = 0;

  static const int _pageSize = 48;

  @override
  void initState() {
    super.initState();
    _loadAlbumsAndInitialPhotos();
  }

  int _selectionIndexOf(AssetEntity asset) {
    return _selectedAssets.indexWhere((e) => e.id == asset.id);
  }

  void _onTileTapped(AssetEntity asset) {
    if (!widget.multiSelect) {
      Navigator.of(context).pop(asset);
      return;
    }

    final existingIdx = _selectionIndexOf(asset);
    if (existingIdx >= 0) {
      setState(() => _selectedAssets.removeAt(existingIdx));
      return;
    }

    if (_selectedAssets.length >= widget.maxSelection) {
      final s = AppStrings.read(context);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.maxSelectionSnack(widget.maxSelection))),
      );
      return;
    }

    setState(() => _selectedAssets.add(asset));
  }

  Future<void> _openFullscreenPreview(AssetEntity asset) async {
    final isCurrentlySelected =
        widget.multiSelect && _selectionIndexOf(asset) >= 0;

    final action = await Navigator.of(context).push<bool>(
      MaterialPageRoute<bool>(
        builder: (_) => _GalleryAssetFullscreenPreview(
          asset: asset,
          multiSelect: widget.multiSelect,
          isSelected: isCurrentlySelected,
        ),
      ),
    );

    if (action == true && mounted) {
      _onTileTapped(asset);
    }
  }

  Future<void> _loadAlbumsAndInitialPhotos() async {
    setState(() {
      _isLoading = true;
      _permissionDenied = false;
      _showAlbumList = false;
    });

    final perm = await _galleryService.requestGalleryPermission();
    if (!mounted) return;
    if (!perm.hasAccess) {
      setState(() {
        _isLoading = false;
        _permissionDenied = true;
        _isLimitedAccess = false;
      });
      return;
    }

    final albums = await _galleryService.loadImageAlbums();
    if (!mounted) return;

    if (albums.isEmpty) {
      setState(() {
        _albums = const [];
        _selectedAlbum = null;
        _assets.clear();
        _isLimitedAccess = perm == PermissionState.limited;
        _hasMore = false;
        _isLoading = false;
      });
      return;
    }

    final initialAlbum = albums.first;
    final firstBatch = await _galleryService.loadAlbumImages(
      initialAlbum.album,
      page: 0,
      pageSize: _pageSize,
    );
    if (!mounted) return;

    setState(() {
      _albums = albums;
      _selectedAlbum = initialAlbum;
      _assets
        ..clear()
        ..addAll(firstBatch);
      _page = 1;
      _hasMore = firstBatch.length == _pageSize;
      _isLimitedAccess = perm == PermissionState.limited;
      _isLoading = false;
    });
  }

  Future<void> _selectAlbum(GalleryAlbumInfo albumInfo) async {
    setState(() {
      _selectedAlbum = albumInfo;
      _showAlbumList = false;
      _isLoading = true;
      _assets.clear();
      _page = 0;
      _hasMore = true;
    });

    final batch = await _galleryService.loadAlbumImages(
      albumInfo.album,
      page: 0,
      pageSize: _pageSize,
    );
    if (!mounted) return;

    setState(() {
      _assets
        ..clear()
        ..addAll(batch);
      _page = 1;
      _hasMore = batch.length == _pageSize;
      _isLoading = false;
    });
  }

  Future<void> _loadMore() async {
    final album = _selectedAlbum?.album;
    if (album == null || _isLoading || _isLoadingMore || !_hasMore) return;

    setState(() => _isLoadingMore = true);
    final batch = await _galleryService.loadAlbumImages(
      album,
      page: _page,
      pageSize: _pageSize,
    );
    if (!mounted) return;

    setState(() {
      _assets.addAll(batch);
      _page++;
      _hasMore = batch.length == _pageSize;
      _isLoadingMore = false;
    });
  }

  Future<void> _manageLimitedSelection() async {
    await _galleryService.presentLimitedGalleryPicker();
    if (!mounted) return;
    await _loadAlbumsAndInitialPhotos();
  }

  String _albumTitle(GalleryAlbumInfo info, AppStrings s) {
    return info.album.isAll ? s.allPhotosAlbum : info.album.name;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = AppStrings.of(context);

    return DraggableScrollableSheet(
      expand: false,
      initialChildSize: 0.84,
      minChildSize: 0.5,
      maxChildSize: 0.95,
      builder: (context, scrollController) {
        return Column(
          children: [
            const SizedBox(height: 10),
            Container(
              width: 40,
              height: 4,
              decoration: BoxDecoration(
                color: theme.colorScheme.outlineVariant,
                borderRadius: BorderRadius.circular(2),
              ),
            ),
            Padding(
              padding: const EdgeInsets.fromLTRB(12, 10, 8, 6),
              child: Row(
                children: [
                  Expanded(
                    child: _selectedAlbum != null
                        ? InkWell(
                            borderRadius: BorderRadius.circular(12),
                            onTap: () => setState(
                              () => _showAlbumList = !_showAlbumList,
                            ),
                            child: Padding(
                              padding: const EdgeInsets.symmetric(
                                horizontal: 6,
                                vertical: 6,
                              ),
                              child: Row(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Flexible(
                                    child: Text(
                                      _albumTitle(_selectedAlbum!, s),
                                      maxLines: 1,
                                      overflow: TextOverflow.ellipsis,
                                      style: theme.textTheme.titleMedium
                                          ?.copyWith(
                                        fontWeight: FontWeight.bold,
                                      ),
                                    ),
                                  ),
                                  const SizedBox(width: 4),
                                  Text(
                                    '(${_selectedAlbum!.assetCount})',
                                    style: theme.textTheme.bodySmall?.copyWith(
                                      color:
                                          theme.colorScheme.onSurfaceVariant,
                                    ),
                                  ),
                                  const SizedBox(width: 2),
                                  Icon(
                                    _showAlbumList
                                        ? Icons.keyboard_arrow_up_rounded
                                        : Icons.keyboard_arrow_down_rounded,
                                  ),
                                ],
                              ),
                            ),
                          )
                        : Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 6),
                            child: Text(
                              widget.multiSelect
                                  ? s.pickMultiPhotosTitle
                                  : s.pickSinglePhotoTitle,
                              style: theme.textTheme.titleMedium?.copyWith(
                                fontWeight: FontWeight.bold,
                              ),
                            ),
                          ),
                  ),
                  IconButton(
                    icon: const Icon(Icons.close_rounded),
                    onPressed: () => Navigator.of(context).pop(),
                  ),
                ],
              ),
            ),
            if (!_permissionDenied && _albums.isNotEmpty)
              Padding(
                padding: const EdgeInsets.fromLTRB(18, 0, 18, 8),
                child: Align(
                  alignment: Alignment.centerLeft,
                  child: Text(
                    _showAlbumList
                        ? s.pickAlbumHint
                        : widget.multiSelect
                            ? s.galleryMultiHint
                            : s.gallerySingleHint,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                  ),
                ),
              ),
            if (_isLimitedAccess)
              Container(
                margin: const EdgeInsets.fromLTRB(12, 0, 12, 8),
                padding: const EdgeInsets.symmetric(
                  horizontal: 12,
                  vertical: 8,
                ),
                decoration: BoxDecoration(
                  color: theme.colorScheme.secondaryContainer
                      .withValues(alpha: 0.6),
                  borderRadius: BorderRadius.circular(12),
                ),
                child: Row(
                  children: [
                    Icon(
                      Icons.info_outline_rounded,
                      size: 18,
                      color: theme.colorScheme.onSecondaryContainer,
                    ),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        s.limitedAccessBanner,
                        style: theme.textTheme.bodySmall,
                      ),
                    ),
                    TextButton(
                      onPressed: _manageLimitedSelection,
                      child: Text(s.manageBtn),
                    ),
                  ],
                ),
              ),
            const Divider(height: 1),
            Expanded(
              child: _showAlbumList
                  ? _buildAlbumList(scrollController, theme, s)
                  : _buildPhotoGrid(scrollController, theme, s),
            ),
            if (widget.multiSelect && !_permissionDenied)
              _buildMultiSelectBar(theme, s),
          ],
        );
      },
    );
  }

  Widget _buildMultiSelectBar(ThemeData theme, AppStrings s) {
    final count = _selectedAssets.length;
    return Container(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 14),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          Expanded(
            child: Text(
              count == 0 ? s.noPhotoSelected : s.selectedPhotosCount(count),
              style: theme.textTheme.titleSmall?.copyWith(
                fontWeight: FontWeight.w600,
              ),
            ),
          ),
          if (count > 0)
            TextButton(
              onPressed: () => setState(() => _selectedAssets.clear()),
              child: Text(s.reset),
            ),
          const SizedBox(width: 6),
          FilledButton.icon(
            onPressed: count > 0
                ? () => Navigator.of(context).pop(
                      List<AssetEntity>.unmodifiable(_selectedAssets),
                    )
                : null,
            icon: const Icon(Icons.document_scanner_rounded, size: 18),
            label: Text(s.processCountBtn(count)),
          ),
        ],
      ),
    );
  }

  Widget _buildAlbumList(
    ScrollController scrollController,
    ThemeData theme,
    AppStrings s,
  ) {
    return ListView.separated(
      controller: scrollController,
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: _albums.length,
      separatorBuilder: (_, _) => const Divider(height: 1, indent: 84),
      itemBuilder: (context, index) {
        final info = _albums[index];
        final isSelected = _selectedAlbum?.album.id == info.album.id;
        return ListTile(
          contentPadding: const EdgeInsets.symmetric(
            horizontal: 16,
            vertical: 6,
          ),
          leading: SizedBox(
            width: 56,
            height: 56,
            child: info.coverAsset != null
                ? _GalleryThumbTile(
                    key: ValueKey('cover_${info.album.id}'),
                    asset: info.coverAsset!,
                    onTap: () => _selectAlbum(info),
                  )
                : Container(
                    decoration: BoxDecoration(
                      color: theme.colorScheme.surfaceContainerHighest,
                      borderRadius: BorderRadius.circular(10),
                    ),
                    child: const Icon(Icons.folder_outlined),
                  ),
          ),
          title: Text(
            _albumTitle(info, s),
            style: TextStyle(
              fontWeight: isSelected ? FontWeight.bold : FontWeight.w500,
            ),
          ),
          subtitle: Text(s.albumPhotoCount(info.assetCount)),
          trailing: isSelected
              ? Icon(
                  Icons.check_circle_rounded,
                  color: theme.colorScheme.primary,
                )
              : null,
          onTap: () => _selectAlbum(info),
        );
      },
    );
  }

  Widget _buildPhotoGrid(
    ScrollController scrollController,
    ThemeData theme,
    AppStrings s,
  ) {
    if (_permissionDenied) {
      return Center(
        child: Padding(
          padding: const EdgeInsets.all(24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Icon(
                Icons.photo_library_outlined,
                size: 56,
                color: theme.colorScheme.outline,
              ),
              const SizedBox(height: 12),
              Text(
                s.galleryPermTitle,
                style: theme.textTheme.titleMedium,
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 6),
              Text(
                s.galleryPermBody,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              FilledButton.icon(
                onPressed: _galleryService.openSettings,
                icon: const Icon(Icons.settings_rounded),
                label: Text(s.openSettingsBtn),
              ),
            ],
          ),
        ),
      );
    }

    if (_isLoading && _assets.isEmpty) {
      return const Center(child: CircularProgressIndicator());
    }

    if (_assets.isEmpty) {
      return Center(
        child: Text(
          s.emptyAlbumText,
          style: theme.textTheme.bodyMedium?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
      );
    }

    return NotificationListener<ScrollNotification>(
      onNotification: (notification) {
        if (notification.metrics.pixels >=
            notification.metrics.maxScrollExtent - 250) {
          _loadMore();
        }
        return false;
      },
      child: GridView.builder(
        controller: scrollController,
        padding: const EdgeInsets.all(8),
        gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(
          crossAxisCount: 3,
          crossAxisSpacing: 6,
          mainAxisSpacing: 6,
        ),
        itemCount: _assets.length + (_hasMore ? 1 : 0),
        itemBuilder: (context, index) {
          if (index >= _assets.length) {
            return const Center(
              child: Padding(
                padding: EdgeInsets.all(12),
                child: CircularProgressIndicator(strokeWidth: 2),
              ),
            );
          }

          final asset = _assets[index];
          final selIdx = widget.multiSelect ? _selectionIndexOf(asset) : -1;
          return _GalleryThumbTile(
            key: ValueKey(asset.id),
            asset: asset,
            selectionOrder: selIdx >= 0 ? selIdx + 1 : null,
            showSelectionRing: widget.multiSelect,
            onTap: () => _onTileTapped(asset),
            onLongPress: () => _openFullscreenPreview(asset),
          );
        },
      ),
    );
  }
}

class _GalleryAssetFullscreenPreview extends StatelessWidget {
  final AssetEntity asset;
  final bool multiSelect;
  final bool isSelected;

  const _GalleryAssetFullscreenPreview({
    required this.asset,
    required this.multiSelect,
    required this.isSelected,
  });

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(s.previewPhotoTitle),
        actions: [
          TextButton.icon(
            style: TextButton.styleFrom(foregroundColor: Colors.white),
            onPressed: () => Navigator.of(context).pop(true),
            icon: Icon(
              isSelected
                  ? Icons.remove_circle_outline_rounded
                  : Icons.check_circle_outline_rounded,
            ),
            label: Text(
              multiSelect && isSelected
                  ? s.unselectPhotoBtn
                  : s.selectThisPhotoBtn,
            ),
          ),
        ],
      ),
      body: FutureBuilder<Uint8List?>(
        future: asset.originBytes,
        builder: (context, snapshot) {
          if (snapshot.connectionState == ConnectionState.waiting) {
            return const Center(
              child: CircularProgressIndicator(color: Colors.white),
            );
          }
          final bytes = snapshot.data;
          if (bytes == null) {
            return Center(
              child: Text(
                s.fullscreenLoadFailed,
                style: const TextStyle(color: Colors.white70),
              ),
            );
          }
          return Center(
            child: InteractiveViewer(
              minScale: 0.5,
              maxScale: 5.0,
              child: Image.memory(bytes),
            ),
          );
        },
      ),
    );
  }
}

class _GalleryThumbTile extends StatefulWidget {
  final AssetEntity asset;
  final VoidCallback onTap;
  final VoidCallback? onLongPress;
  final int? selectionOrder;
  final bool showSelectionRing;

  const _GalleryThumbTile({
    super.key,
    required this.asset,
    required this.onTap,
    this.onLongPress,
    this.selectionOrder,
    this.showSelectionRing = false,
  });

  @override
  State<_GalleryThumbTile> createState() => _GalleryThumbTileState();
}

class _GalleryThumbTileState extends State<_GalleryThumbTile> {
  late final Future<Uint8List?> _thumbFuture;

  @override
  void initState() {
    super.initState();
    _thumbFuture = widget.asset.thumbnailDataWithSize(
      const ThumbnailSize.square(240),
      quality: 80,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final isSelected = widget.selectionOrder != null;

    return ClipRRect(
      borderRadius: BorderRadius.circular(10),
      child: Material(
        color: theme.colorScheme.surfaceContainerHighest,
        child: InkWell(
          onTap: widget.onTap,
          onLongPress: widget.onLongPress,
          child: Stack(
            fit: StackFit.expand,
            children: [
              FutureBuilder<Uint8List?>(
                future: _thumbFuture,
                builder: (context, snapshot) {
                  final bytes = snapshot.data;
                  if (bytes == null) {
                    return const Center(
                      child: Icon(Icons.image_outlined, size: 28),
                    );
                  }
                  return Image.memory(
                    bytes,
                    fit: BoxFit.cover,
                    gaplessPlayback: true,
                  );
                },
              ),
              if (isSelected)
                Container(
                  decoration: BoxDecoration(
                    color: theme.colorScheme.primary.withValues(alpha: 0.24),
                    border: Border.all(
                      color: theme.colorScheme.primary,
                      width: 3,
                    ),
                    borderRadius: BorderRadius.circular(10),
                  ),
                ),
              if (widget.showSelectionRing)
                Positioned(
                  top: 6,
                  right: 6,
                  child: Container(
                    width: 24,
                    height: 24,
                    alignment: Alignment.center,
                    decoration: BoxDecoration(
                      color: isSelected
                          ? theme.colorScheme.primary
                          : Colors.black.withValues(alpha: 0.4),
                      shape: BoxShape.circle,
                      border: Border.all(color: Colors.white, width: 1.5),
                    ),
                    child: isSelected
                        ? Text(
                            '${widget.selectionOrder}',
                            style: const TextStyle(
                              color: Colors.white,
                              fontSize: 11,
                              fontWeight: FontWeight.bold,
                            ),
                          )
                        : null,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}
