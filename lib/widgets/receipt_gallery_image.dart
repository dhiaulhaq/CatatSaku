import 'dart:typed_data';

import 'package:material_ui/material_ui.dart';
import 'package:photo_manager/photo_manager.dart';

import '../l10n/app_strings.dart';
import '../services/gallery_receipt_service.dart';

/// Displays a receipt image fetched on-demand from the device's native gallery
/// using its saved permanent [galleryAssetId]. Handles deleted photos gracefully.
class ReceiptGalleryImage extends StatefulWidget {
  final String galleryAssetId;
  final double height;
  final bool allowFullscreen;

  const ReceiptGalleryImage({
    super.key,
    required this.galleryAssetId,
    this.height = 200,
    this.allowFullscreen = true,
  });

  @override
  State<ReceiptGalleryImage> createState() => _ReceiptGalleryImageState();
}

class _ReceiptGalleryImageState extends State<ReceiptGalleryImage> {
  final _galleryService = GalleryReceiptService();
  late Future<({AssetEntity? asset, Uint8List? previewBytes})> _loadFuture;

  @override
  void initState() {
    super.initState();
    _loadFuture = _load();
  }

  @override
  void didUpdateWidget(covariant ReceiptGalleryImage oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.galleryAssetId != widget.galleryAssetId) {
      _loadFuture = _load();
    }
  }

  Future<({AssetEntity? asset, Uint8List? previewBytes})> _load() async {
    final asset = await _galleryService.resolveGalleryAsset(
      widget.galleryAssetId,
    );
    if (asset == null) {
      return (asset: null, previewBytes: null);
    }
    final bytes = await asset.thumbnailDataWithSize(
      const ThumbnailSize(900, 900),
      quality: 88,
    );
    return (asset: asset, previewBytes: bytes);
  }

  void _openFullscreen(BuildContext context, AssetEntity asset) {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => _ReceiptFullscreenViewer(asset: asset),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = AppStrings.of(context);

    return FutureBuilder<({AssetEntity? asset, Uint8List? previewBytes})>(
      future: _loadFuture,
      builder: (context, snapshot) {
        if (snapshot.connectionState == ConnectionState.waiting) {
          return Container(
            height: widget.height,
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
            ),
            child: const Center(child: CircularProgressIndicator()),
          );
        }

        final data = snapshot.data;
        if (data == null || data.asset == null || data.previewBytes == null) {
          return Container(
            height: widget.height * 0.75,
            width: double.infinity,
            padding: const EdgeInsets.all(16),
            decoration: BoxDecoration(
              color: theme.colorScheme.surfaceContainerHighest,
              borderRadius: BorderRadius.circular(14),
              border: Border.all(color: theme.colorScheme.outlineVariant),
            ),
            child: Column(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                Icon(
                  Icons.broken_image_outlined,
                  size: 36,
                  color: theme.colorScheme.onSurfaceVariant,
                ),
                const SizedBox(height: 8),
                Text(
                  s.receiptMissingTitle,
                  style: theme.textTheme.titleSmall,
                  textAlign: TextAlign.center,
                ),
                const SizedBox(height: 4),
                Text(
                  s.receiptMissingSubtitle,
                  style: theme.textTheme.bodySmall?.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  textAlign: TextAlign.center,
                ),
              ],
            ),
          );
        }

        return GestureDetector(
          onTap: widget.allowFullscreen
              ? () => _openFullscreen(context, data.asset!)
              : null,
          child: Stack(
            children: [
              ClipRRect(
                borderRadius: BorderRadius.circular(14),
                child: Image.memory(
                  data.previewBytes!,
                  height: widget.height,
                  width: double.infinity,
                  fit: BoxFit.cover,
                ),
              ),
              if (widget.allowFullscreen)
                Positioned(
                  right: 10,
                  bottom: 10,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 6,
                    ),
                    decoration: BoxDecoration(
                      color: Colors.black.withValues(alpha: 0.65),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const Icon(
                          Icons.zoom_in_rounded,
                          size: 16,
                          color: Colors.white,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          s.zoomInLabel,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 12,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
            ],
          ),
        );
      },
    );
  }
}

class _ReceiptFullscreenViewer extends StatelessWidget {
  final AssetEntity asset;

  const _ReceiptFullscreenViewer({required this.asset});

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    return Scaffold(
      backgroundColor: Colors.black,
      appBar: AppBar(
        backgroundColor: Colors.black,
        foregroundColor: Colors.white,
        title: Text(s.fullscreenReceiptTitle),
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

/// Receipt thumbnail loaded from the device gallery that opens the fullscreen
/// pinch-to-zoom viewer when tapped. Supports square ([size]) or custom [width]/[height].
class ReceiptThumbnailButton extends StatefulWidget {
  final String galleryAssetId;
  final double size;
  final double? width;
  final double? height;

  const ReceiptThumbnailButton({
    super.key,
    required this.galleryAssetId,
    this.size = 48,
    this.width,
    this.height,
  });

  @override
  State<ReceiptThumbnailButton> createState() => _ReceiptThumbnailButtonState();
}

class _ReceiptThumbnailButtonState extends State<ReceiptThumbnailButton> {
  final _galleryService = GalleryReceiptService();
  late Future<({AssetEntity? asset, Uint8List? thumb})> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  @override
  void didUpdateWidget(covariant ReceiptThumbnailButton oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.galleryAssetId != widget.galleryAssetId) {
      _future = _load();
    }
  }

  Future<({AssetEntity? asset, Uint8List? thumb})> _load() async {
    final asset = await _galleryService.resolveGalleryAsset(
      widget.galleryAssetId,
    );
    if (asset == null) return (asset: null, thumb: null);
    final w = widget.width ?? widget.size;
    final h = widget.height ?? widget.size;
    final thumbSize = h > w * 1.3
        ? const ThumbnailSize(360, 540)
        : const ThumbnailSize.square(240);
    final thumb = await asset.thumbnailDataWithSize(
      thumbSize,
      quality: 84,
    );
    return (asset: asset, thumb: thumb);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final boxWidth = widget.width ?? widget.size;
    final boxHeight = widget.height ?? widget.size;

    return FutureBuilder<({AssetEntity? asset, Uint8List? thumb})>(
      future: _future,
      builder: (context, snapshot) {
        final data = snapshot.data;
        final hasPhoto =
            data != null && data.asset != null && data.thumb != null;

        return InkWell(
          borderRadius: BorderRadius.circular(12),
          onTap: hasPhoto
              ? () {
                  Navigator.of(context).push(
                    MaterialPageRoute<void>(
                      builder: (_) =>
                          _ReceiptFullscreenViewer(asset: data.asset!),
                    ),
                  );
                }
              : null,
          child: ClipRRect(
            borderRadius: BorderRadius.circular(12),
            child: Container(
              width: boxWidth,
              height: boxHeight,
              color: theme.colorScheme.surfaceContainerHighest,
              child: hasPhoto
                  ? Stack(
                      fit: StackFit.expand,
                      children: [
                        Image.memory(data.thumb!, fit: BoxFit.cover),
                        Positioned(
                          right: 4,
                          bottom: 4,
                          child: Container(
                            padding: const EdgeInsets.all(4),
                            decoration: BoxDecoration(
                              color: Colors.black.withValues(alpha: 0.6),
                              borderRadius: BorderRadius.circular(8),
                            ),
                            child: const Icon(
                              Icons.zoom_in_rounded,
                              size: 14,
                              color: Colors.white,
                            ),
                          ),
                        ),
                      ],
                    )
                  : Icon(
                      Icons.receipt_long_outlined,
                      size: 24,
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
            ),
          ),
        );
      },
    );
  }
}
