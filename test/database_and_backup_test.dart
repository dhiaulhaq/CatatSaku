import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/data/app_database.dart';
import 'package:money_tracker/data/backup_service.dart';
import 'package:money_tracker/models/category_model.dart';
import 'package:money_tracker/models/transaction_model.dart';
import 'package:money_tracker/models/transaction_type.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('AppDatabase & BackupService (Offline SQLite)', () {
    late AppDatabase db;
    late BackupService backup;

    setUp(() {
      db = AppDatabase.forTest(inMemoryDatabasePath);
      backup = BackupService(database: db);
    });

    tearDown(() async {
      await db.close();
    });

    test('seeds default categories on first open and supports CRUD', () async {
      final defaults = await db.getCategories();
      expect(defaults.length, greaterThanOrEqualTo(10));

      final customId = await db.insertCategory(
        CategoryModel(
          name: 'Hobi & Gadget',
          type: TransactionType.expense,
          iconKey: 'phone_android',
          colorValue: 0xFF1E88E5,
          createdAt: DateTime(2026, 11, 1),
        ),
      );

      final now = DateTime(2026, 11, 28, 9, 30);
      final txId = await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 150000,
          categoryId: customId,
          title: 'Kabel USB-C',
          note: 'Beli di toko elektronik, garansi 1 thn',
          date: now,
          receiptGalleryId: 'gallery-asset-12345',
          createdAt: now,
          updatedAt: now,
        ),
      );
      expect(txId, greaterThan(0));

      final monthList = await db.getTransactionsByMonth(2026, 11);
      expect(monthList.length, 1);
      expect(monthList.first.receiptGalleryId, 'gallery-asset-12345');
      expect(monthList.first.amount, 150000);

      // Deleting category keeps transaction safe with categoryId = null (ON DELETE SET NULL).
      await db.deleteCategory(customId);
      final afterDelete = await db.getTransactionsByMonth(2026, 11);
      expect(afterDelete.length, 1);
      expect(afterDelete.first.categoryId, isNull);
    });

    test('supports global search across all years and custom date range filter',
        () async {
      final cats = await db.getCategories(type: TransactionType.expense);
      final catId = cats.first.id;

      Future<void> add(String title, int amount, DateTime date) async {
        await db.insertTransaction(
          TransactionModel(
            type: TransactionType.expense,
            amount: amount,
            categoryId: catId,
            title: title,
            date: date,
            createdAt: date,
            updatedAt: date,
          ),
        );
      }

      await add('Kopi Kenangan Des', 35000, DateTime(2025, 12, 19, 10, 0));
      await add('Kopi Kenangan Jan', 40000, DateTime(2026, 1, 3, 18, 30));
      await add('Kopi Kenangan Nov', 45000, DateTime(2026, 11, 28, 9, 0));
      await add('Belanja Lain', 90000, DateTime(2025, 12, 18, 23, 0));

      // Global search spans 2025 and 2026 regardless of active month.
      final globalMatches = await db.searchAllTransactions('Kopi Kenangan');
      expect(globalMatches.length, 3);
      expect(globalMatches.first.date.year, 2026);
      expect(globalMatches.last.date.year, 2025);

      // Custom date range: 19 Des 2025 s/d 3 Jan 2026 (inclusive).
      final ranged = await db.getTransactionsByDateRange(
        DateTime(2025, 12, 19),
        DateTime(2026, 1, 3),
      );
      expect(ranged.length, 2);
      expect(
        ranged.map((t) => t.title).toSet(),
        {'Kopi Kenangan Des', 'Kopi Kenangan Jan'},
      );
    });

    test('persists theme setting and erases all data while preserving settings',
        () async {
      await db.setSetting('theme_mode', 'dark');
      expect(await db.getSetting('theme_mode'), 'dark');

      final customCatId = await db.insertCategory(
        CategoryModel(
          name: 'Custom Sementara',
          type: TransactionType.expense,
          iconKey: 'star',
          colorValue: 0xFF1E88E5,
          createdAt: DateTime(2026, 11, 1),
        ),
      );

      final d = DateTime(2026, 11, 28);
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 50000,
          categoryId: customCatId,
          title: 'Tes Hapus',
          date: d,
          createdAt: d,
          updatedAt: d,
        ),
      );

      await db.eraseAllData();

      expect(await db.getAllTransactions(), isEmpty);
      final catsAfter = await db.getCategories();
      expect(catsAfter.any((c) => c.name == 'Custom Sementara'), isFalse);
      expect(catsAfter.length, greaterThanOrEqualTo(10));
      // Theme setting stays preserved after data erase.
      expect(await db.getSetting('theme_mode'), 'dark');
    });

    test('exports valid CSV and restores JSON backup accurately', () async {
      final categories = await db.getCategories(type: TransactionType.expense);
      final foodCat = categories.first;
      final date = DateTime(2026, 11, 20, 12, 0);

      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 45000,
          categoryId: foodCat.id,
          title: 'Warung "Sederhana", Jakarta',
          note: 'Makan siang',
          date: date,
          receiptGalleryId: 'asset-999',
          createdAt: date,
          updatedAt: date,
        ),
      );

      final csv = await backup.buildCsvString();
      expect(
        csv,
        contains(
          'id,tanggal,tipe,nominal,kategori,judul,catatan,referensi_galeri_id',
        ),
      );
      expect(csv, contains('"Warung ""Sederhana"", Jakarta"'));
      expect(csv, contains('asset-999'));

      final jsonBackup = await backup.buildJsonBackupString();
      expect(jsonBackup, contains('"app": "CatatSaku"'));

      // Restore into a fresh in-memory database (replace mode).
      final db2 = AppDatabase.forTest(inMemoryDatabasePath);
      final backup2 = BackupService(database: db2);
      final restoreStats = await backup2.restoreFromJsonString(
        jsonBackup,
        replaceExisting: true,
      );

      expect(restoreStats.transactionsCount, 1);
      expect(restoreStats.categoriesCount, greaterThanOrEqualTo(10));

      final restoredTx = await db2.getAllTransactions();
      expect(restoredTx.length, 1);
      expect(restoredTx.first.amount, 45000);
      expect(restoredTx.first.receiptGalleryId, 'asset-999');
      expect(restoredTx.first.categoryId, isNotNull);

      await db2.close();
    });
  });
}
