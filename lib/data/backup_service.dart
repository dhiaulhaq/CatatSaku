import 'dart:convert';
import 'dart:io';

import 'package:file_picker/file_picker.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:share_plus/share_plus.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import 'app_database.dart';

class BackupPayload {
  final int version;
  final DateTime exportedAt;
  final List<CategoryModel> categories;
  final List<TransactionModel> transactions;

  const BackupPayload({
    required this.version,
    required this.exportedAt,
    required this.categories,
    required this.transactions,
  });
}

class BackupService {
  static const int currentBackupVersion = 1;

  final AppDatabase _db;

  BackupService({AppDatabase? database}) : _db = database ?? AppDatabase.instance;

  /// Generates RFC 4180 compliant CSV text from all transactions.
  Future<String> buildCsvString() async {
    final categories = await _db.getCategories();
    final transactions = await _db.getAllTransactions();
    return formatCsv(categories: categories, transactions: transactions);
  }

  static String formatCsv({
    required List<CategoryModel> categories,
    required List<TransactionModel> transactions,
  }) {
    final categoryNames = {
      for (final c in categories)
        if (c.id != null) c.id!: c.name,
    };

    final buffer = StringBuffer();
    buffer.writeln(
      'id,tanggal,tipe,nominal,kategori,judul,catatan,referensi_galeri_id',
    );

    for (final tx in transactions) {
      final catName =
          tx.categoryId != null ? (categoryNames[tx.categoryId!] ?? '') : '';
      final row = [
        tx.id?.toString() ?? '',
        tx.date.toIso8601String(),
        tx.type.dbValue,
        tx.amount.toString(),
        catName,
        tx.title,
        tx.note ?? '',
        tx.receiptGalleryId ?? '',
      ].map(_escapeCsvField).join(',');
      buffer.writeln(row);
    }

    return buffer.toString();
  }

  static String _escapeCsvField(String value) {
    final needsQuotes = value.contains(',') ||
        value.contains('"') ||
        value.contains('\n') ||
        value.contains('\r');
    if (!needsQuotes) return value;
    return '"${value.replaceAll('"', '""')}"';
  }

  /// Generates full JSON backup string containing categories & transactions.
  Future<String> buildJsonBackupString() async {
    final categories = await _db.getCategories();
    final transactions = await _db.getAllTransactions();
    return formatJsonBackup(categories: categories, transactions: transactions);
  }

  static String formatJsonBackup({
    required List<CategoryModel> categories,
    required List<TransactionModel> transactions,
  }) {
    final categoryNames = {
      for (final c in categories)
        if (c.id != null) c.id!: c.name,
    };

    final payload = {
      'app': 'CatatSaku',
      'version': currentBackupVersion,
      'exported_at': DateTime.now().toIso8601String(),
      'categories': categories.map((c) => c.toJson()).toList(),
      'transactions': transactions
          .map(
            (t) => t.toJson(
              categoryName:
                  t.categoryId != null ? categoryNames[t.categoryId!] : null,
            ),
          )
          .toList(),
    };

    return const JsonEncoder.withIndent('  ').convert(payload);
  }

  static BackupPayload parseJsonBackup(String jsonString) {
    final decoded = jsonDecode(jsonString);
    if (decoded is! Map<String, dynamic>) {
      throw const FormatException('Format file backup tidak valid.');
    }

    final rawCategories = decoded['categories'];
    final rawTransactions = decoded['transactions'];
    if (rawCategories is! List || rawTransactions is! List) {
      throw const FormatException(
        'File backup harus memiliki daftar categories dan transactions.',
      );
    }

    final categories = rawCategories
        .whereType<Map>()
        .map((e) => CategoryModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    final transactions = rawTransactions
        .whereType<Map>()
        .map((e) => TransactionModel.fromJson(Map<String, dynamic>.from(e)))
        .toList();

    return BackupPayload(
      version: (decoded['version'] as num?)?.toInt() ?? 1,
      exportedAt: DateTime.tryParse(decoded['exported_at'] as String? ?? '') ??
          DateTime.now(),
      categories: categories,
      transactions: transactions,
    );
  }

  Future<File> _writeTempFile(String fileName, String contents) async {
    final dir = await getTemporaryDirectory();
    final file = File(p.join(dir.path, fileName));
    return file.writeAsString(contents, encoding: utf8);
  }

  Future<String> exportAndShareCsv() async {
    final csv = await buildCsvString();
    final stamp = _fileTimestamp();
    final file = await _writeTempFile('catatsaku_export_$stamp.csv', csv);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'text/csv')],
        subject: 'Export Transaksi CatatSaku ($stamp)',
        text: 'File export CSV dari aplikasi CatatSaku (offline).',
      ),
    );
    return file.path;
  }

  Future<String> exportAndShareJson() async {
    final jsonText = await buildJsonBackupString();
    final stamp = _fileTimestamp();
    final file = await _writeTempFile('catatsaku_backup_$stamp.json', jsonText);

    await SharePlus.instance.share(
      ShareParams(
        files: [XFile(file.path, mimeType: 'application/json')],
        subject: 'Backup CatatSaku ($stamp)',
        text: 'File backup JSON lengkap dari aplikasi CatatSaku.',
      ),
    );
    return file.path;
  }

  /// Opens native file picker to select a `.json` backup and restores it into SQLite.
  /// Returns null if user cancels.
  Future<({int categoriesCount, int transactionsCount})?> pickAndRestoreJson({
    required bool replaceExisting,
  }) async {
    final picked = await FilePicker.pickFile(
      dialogTitle: 'Pilih file backup JSON CatatSaku',
      type: FileType.custom,
      allowedExtensions: ['json'],
    );
    if (picked == null) return null;

    final bytes = await picked.readAsBytes();
    final content = utf8.decode(bytes);

    return restoreFromJsonString(content, replaceExisting: replaceExisting);
  }

  Future<({int categoriesCount, int transactionsCount})> restoreFromJsonString(
    String jsonString, {
    required bool replaceExisting,
  }) async {
    final payload = parseJsonBackup(jsonString);
    return _db.restoreBackup(
      categories: payload.categories,
      transactions: payload.transactions,
      replaceExisting: replaceExisting,
    );
  }

  String _fileTimestamp() {
    final now = DateTime.now();
    final y = now.year.toString();
    final m = now.month.toString().padLeft(2, '0');
    final d = now.day.toString().padLeft(2, '0');
    final h = now.hour.toString().padLeft(2, '0');
    final min = now.minute.toString().padLeft(2, '0');
    return '$y$m${d}_$h$min';
  }
}
