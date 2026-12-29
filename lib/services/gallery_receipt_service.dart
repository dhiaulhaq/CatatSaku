import 'dart:io';

import 'package:image_picker/image_picker.dart';
import 'package:photo_manager/photo_manager.dart';

class GalleryAlbumInfo {
  final AssetPathEntity album;
  final int assetCount;
  final AssetEntity? coverAsset;

  const GalleryAlbumInfo({
    required this.album,
    required this.assetCount,
    required this.coverAsset,
  });

  String get displayName => album.isAll ? 'Semua Foto' : album.name;
}

class GalleryReceiptPickResult {
  /// Permanent ID in the device's native gallery (MediaStore / PHAsset).
  final String galleryAssetId;

  /// Temporary readable file path used only during immediate on-device OCR scanning.
  final String scanFilePath;

  const GalleryReceiptPickResult({
    required this.galleryAssetId,
    required this.scanFilePath,
  });
}

/// Manages receipt photos WITHOUT duplicating or storing images inside the app directory.
/// - Gallery pick: browses all device albums/folders via `photo_manager` and stores only `AssetEntity.id`.
/// - Camera capture: saves the captured photo straight to the device Gallery, removes the
///   temporary camera cache file, and stores only the newly created gallery `AssetEntity.id`.
class GalleryReceiptService {
  final ImagePicker _imagePicker = ImagePicker();

  static FilterOptionGroup get _newestFirstFilter => FilterOptionGroup(
        orders: const [
          OrderOption(type: OrderOptionType.createDate, asc: false),
        ],
      );

  Future<PermissionState> requestGalleryPermission() async {
    return PhotoManager.requestPermissionExtend();
  }

  Future<void> openSettings() async {
    await PhotoManager.openSetting();
  }

  Future<void> presentLimitedGalleryPicker() async {
    await PhotoManager.presentLimited(type: RequestType.image);
  }

  /// Loads all non-empty image albums/folders available on the device (e.g., Semua Foto,
  /// Camera, Screenshots, WhatsApp Images, Download, MoneyTracker, etc.), newest-first.
  Future<List<GalleryAlbumInfo>> loadImageAlbums() async {
    final permission = await requestGalleryPermission();
    if (!permission.hasAccess) return const [];

    final rawAlbums = await PhotoManager.getAssetPathList(
      type: RequestType.image,
      onlyAll: false,
      filterOption: _newestFirstFilter,
    );

    final infos = <GalleryAlbumInfo>[];
    for (final album in rawAlbums) {
      final count = await album.assetCountAsync;
      if (count <= 0) continue;
      final firstList = await album.getAssetListRange(start: 0, end: 1);
      infos.add(
        GalleryAlbumInfo(
          album: album,
          assetCount: count,
          coverAsset: firstList.isNotEmpty ? firstList.first : null,
        ),
      );
    }

    // Keep "Semua Foto" (isAll) first, then sort other folders by photo count descending.
    infos.sort((a, b) {
      if (a.album.isAll && !b.album.isAll) return -1;
      if (!a.album.isAll && b.album.isAll) return 1;
      final byCount = b.assetCount.compareTo(a.assetCount);
      if (byCount != 0) return byCount;
      return a.displayName.toLowerCase().compareTo(b.displayName.toLowerCase());
    });

    return infos;
  }

  /// Loads paginated images from a specific device album/folder.
  Future<List<AssetEntity>> loadAlbumImages(
    AssetPathEntity album, {
    int page = 0,
    int pageSize = 48,
  }) async {
    return album.getAssetListPaged(page: page, size: pageSize);
  }

  /// Resolves an existing gallery asset by its saved permanent ID.
  /// Returns `null` if the user deleted the photo from their device gallery or revoked permission.
  Future<AssetEntity?> resolveGalleryAsset(String galleryAssetId) async {
    if (galleryAssetId.trim().isEmpty) return null;
    final permission = await requestGalleryPermission();
    if (!permission.hasAccess) return null;

    final asset = await AssetEntity.fromId(galleryAssetId);
    if (asset == null) return null;
    final exists = await asset.exists;
    return exists ? asset : null;
  }

  /// Captures a receipt via the device camera, saves it to the device's Gallery (album/folder
  /// Pictures/MoneyTracker on Android, Photos Library on iOS), deletes the temp file created
  /// by ImagePicker, and returns the permanent gallery asset ID + readable file path for OCR.
  Future<GalleryReceiptPickResult?> captureFromCameraAndSaveToGallery() async {
    final permission = await requestGalleryPermission();
    if (!permission.hasAccess) {
      throw StateError(
        'Izin akses galeri diperlukan agar foto struk disimpan ke galeri perangkat.',
      );
    }

    final captured = await _imagePicker.pickImage(
      source: ImageSource.camera,
      imageQuality: 90,
    );
    if (captured == null) return null;

    final now = DateTime.now();
    final title = 'CatatSaku_Struk_${now.millisecondsSinceEpoch}.jpg';

    final savedAsset = await PhotoManager.editor.saveImageWithPath(
      captured.path,
      title: title,
      relativePath: 'Pictures/CatatSaku',
    );

    // Clean up temporary file created by image_picker so app storage stays zero-footprint.
    final tempFile = File(captured.path);
    if (await tempFile.exists()) {
      try {
        await tempFile.delete();
      } catch (_) {
        // Ignore cleanup failure; OS temp cache will reclaim it.
      }
    }

    final galleryFile = await savedAsset.file;
    if (galleryFile == null) {
      throw StateError(
        'Foto berhasil disimpan ke galeri tetapi gagal dibaca.',
      );
    }

    return GalleryReceiptPickResult(
      galleryAssetId: savedAsset.id,
      scanFilePath: galleryFile.path,
    );
  }

  /// Prepares an already-selected gallery [AssetEntity] for OCR scanning without copying it permanently.
  Future<GalleryReceiptPickResult?> prepareGalleryAssetForScan(
    AssetEntity asset,
  ) async {
    final file = await asset.file;
    if (file == null) return null;
    return GalleryReceiptPickResult(
      galleryAssetId: asset.id,
      scanFilePath: file.path,
    );
  }
}
