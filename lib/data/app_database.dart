import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import 'default_categories.dart';

class AppDatabase {
  static const String dbName = 'money_tracker.db';
  static const int dbVersion = 2;

  static final AppDatabase instance = AppDatabase._internal();

  Database? _db;
  final String? _customPath;

  AppDatabase._internal() : _customPath = null;

  /// Constructor for isolated testing (e.g., inMemoryDatabasePath).
  AppDatabase.forTest(String path) : _customPath = path;

  Future<Database> get database async {
    if (_db != null && _db!.isOpen) return _db!;
    _db = await _open();
    return _db!;
  }

  Future<Database> _open() async {
    final path = _customPath ?? p.join(await getDatabasesPath(), dbName);
    return openDatabase(
      path,
      version: dbVersion,
      onConfigure: (db) async {
        await db.execute('PRAGMA foreign_keys = ON');
      },
      onCreate: (db, version) async {
        await db.execute('''
          CREATE TABLE categories (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            name TEXT NOT NULL,
            type TEXT NOT NULL,
            icon_key TEXT NOT NULL,
            color_value INTEGER NOT NULL,
            is_default INTEGER NOT NULL DEFAULT 0,
            created_at INTEGER NOT NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE transactions (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            type TEXT NOT NULL,
            amount INTEGER NOT NULL,
            category_id INTEGER,
            title TEXT NOT NULL,
            note TEXT,
            date INTEGER NOT NULL,
            receipt_gallery_id TEXT,
            created_at INTEGER NOT NULL,
            updated_at INTEGER NOT NULL,
            FOREIGN KEY (category_id) REFERENCES categories (id) ON DELETE SET NULL
          )
        ''');

        await db.execute('''
          CREATE TABLE app_settings (
            key TEXT PRIMARY KEY,
            value TEXT NOT NULL
          )
        ''');

        await db.execute(
          'CREATE INDEX idx_transactions_date ON transactions (date DESC)',
        );
        await db.execute(
          'CREATE INDEX idx_transactions_type ON transactions (type)',
        );

        final batch = db.batch();
        for (final category in buildDefaultCategories()) {
          batch.insert('categories', category.toMap());
        }
        await batch.commit(noResult: true);
      },
      onUpgrade: (db, oldVersion, newVersion) async {
        if (oldVersion < 2) {
          await db.execute('''
            CREATE TABLE IF NOT EXISTS app_settings (
              key TEXT PRIMARY KEY,
              value TEXT NOT NULL
            )
          ''');
        }
      },
    );
  }

  Future<void> close() async {
    if (_db != null && _db!.isOpen) {
      await _db!.close();
    }
    _db = null;
  }

  // -------------------------
  // App Settings (Key-Value)
  // -------------------------

  Future<String?> getSetting(String key) async {
    final db = await database;
    final rows = await db.query(
      'app_settings',
      columns: ['value'],
      where: 'key = ?',
      whereArgs: [key],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    return rows.first['value'] as String?;
  }

  Future<void> setSetting(String key, String value) async {
    final db = await database;
    await db.insert(
      'app_settings',
      {'key': key, 'value': value},
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  // -------------------------
  // Categories CRUD
  // -------------------------

  Future<List<CategoryModel>> getCategories({TransactionType? type}) async {
    final db = await database;
    final rows = await db.query(
      'categories',
      where: type != null ? 'type = ?' : null,
      whereArgs: type != null ? [type.dbValue] : null,
      orderBy: 'is_default DESC, name ASC',
    );
    return rows.map(CategoryModel.fromMap).toList();
  }

  Future<int> insertCategory(CategoryModel category) async {
    final db = await database;
    return db.insert('categories', category.toMap());
  }

  Future<int> updateCategory(CategoryModel category) async {
    final db = await database;
    return db.update(
      'categories',
      category.toMap(),
      where: 'id = ?',
      whereArgs: [category.id],
    );
  }

  Future<int> deleteCategory(int id) async {
    final db = await database;
    return db.delete('categories', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------------
  // Transactions CRUD & Queries
  // -------------------------

  Future<List<TransactionModel>> getAllTransactions() async {
    final db = await database;
    final rows = await db.query(
      'transactions',
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<List<TransactionModel>> getTransactionsByMonth(
    int year,
    int month, {
    TransactionType? type,
    String? searchQuery,
  }) async {
    final start = DateTime(year, month, 1);
    final end = DateTime(year, month + 1, 0);
    return getTransactionsByDateRange(
      start,
      end,
      type: type,
      searchQuery: searchQuery,
    );
  }

  /// Queries transactions between [startInclusive] (00:00:00) and [endInclusive] (23:59:59.999).
  Future<List<TransactionModel>> getTransactionsByDateRange(
    DateTime startInclusive,
    DateTime endInclusive, {
    TransactionType? type,
    String? searchQuery,
  }) async {
    final db = await database;
    final start = DateTime(
      startInclusive.year,
      startInclusive.month,
      startInclusive.day,
    ).millisecondsSinceEpoch;
    final endExclusive = DateTime(
      endInclusive.year,
      endInclusive.month,
      endInclusive.day + 1,
    ).millisecondsSinceEpoch;

    final whereParts = <String>['date >= ?', 'date < ?'];
    final whereArgs = <Object?>[start, endExclusive];

    if (type != null) {
      whereParts.add('type = ?');
      whereArgs.add(type.dbValue);
    }

    if (searchQuery != null && searchQuery.trim().isNotEmpty) {
      final q = '%${searchQuery.trim()}%';
      whereParts.add('(title LIKE ? OR note LIKE ?)');
      whereArgs.addAll([q, q]);
    }

    final rows = await db.query(
      'transactions',
      where: whereParts.join(' AND '),
      whereArgs: whereArgs,
      orderBy: 'date DESC, id DESC',
    );
    return rows.map(TransactionModel.fromMap).toList();
  }

  /// Searches across ALL transactions regardless of month/year, matching title,
  /// note, or linked category name.
  Future<List<TransactionModel>> searchAllTransactions(
    String query, {
    TransactionType? type,
  }) async {
    final trimmed = query.trim();
    if (trimmed.isEmpty) return const [];

    final db = await database;
    final q = '%$trimmed%';
    final whereParts = <String>[
      '(t.title LIKE ? OR t.note LIKE ? OR c.name LIKE ?)',
    ];
    final whereArgs = <Object?>[q, q, q];

    if (type != null) {
      whereParts.add('t.type = ?');
      whereArgs.add(type.dbValue);
    }

    final rows = await db.rawQuery('''
      SELECT t.*
      FROM transactions t
      LEFT JOIN categories c ON t.category_id = c.id
      WHERE ${whereParts.join(' AND ')}
      ORDER BY t.date DESC, t.id DESC
    ''', whereArgs);

    return rows.map(TransactionModel.fromMap).toList();
  }

  Future<int> insertTransaction(TransactionModel transaction) async {
    final db = await database;
    return db.insert('transactions', transaction.toMap());
  }

  /// Atomically inserts multiple transactions in a single SQLite batch transaction.
  Future<int> insertTransactionsBatch(
    List<TransactionModel> transactions,
  ) async {
    if (transactions.isEmpty) return 0;
    final db = await database;
    final batch = db.batch();
    for (final tx in transactions) {
      batch.insert('transactions', tx.toMap());
    }
    await batch.commit(noResult: true);
    return transactions.length;
  }

  Future<int> updateTransaction(TransactionModel transaction) async {
    final db = await database;
    return db.update(
      'transactions',
      transaction.toMap(),
      where: 'id = ?',
      whereArgs: [transaction.id],
    );
  }

  Future<int> deleteTransaction(int id) async {
    final db = await database;
    return db.delete('transactions', where: 'id = ?', whereArgs: [id]);
  }

  // -------------------------
  // Bulk Restore & Full Erase
  // -------------------------

  /// Erases all transactions and custom categories, then re-seeds default categories.
  /// App UI settings (e.g., theme preference) are preserved.
  Future<void> eraseAllData() async {
    final db = await database;
    await db.transaction((txn) async {
      await txn.delete('transactions');
      await txn.delete('categories');
      for (final category in buildDefaultCategories()) {
        await txn.insert('categories', category.toMap());
      }
    });
  }

  /// Restores categories and transactions from a backup inside a single SQLite transaction.
  /// If [replaceExisting] is true, existing rows are cleared first; otherwise data is merged.
  Future<({int categoriesCount, int transactionsCount})> restoreBackup({
    required List<CategoryModel> categories,
    required List<TransactionModel> transactions,
    required bool replaceExisting,
  }) async {
    final db = await database;
    return db.transaction((txn) async {
      if (replaceExisting) {
        await txn.delete('transactions');
        await txn.delete('categories');
      }

      final oldIdToNewId = <int, int>{};
      var insertedCategories = 0;

      final existingCatRows = await txn.query('categories');
      final existingByKey = <String, int>{};
      for (final row in existingCatRows) {
        final key =
            '${(row['type'] as String).toLowerCase()}::${(row['name'] as String).trim().toLowerCase()}';
        existingByKey[key] = row['id'] as int;
      }

      for (final cat in categories) {
        final key = '${cat.type.dbValue}::${cat.name.trim().toLowerCase()}';
        if (!replaceExisting && existingByKey.containsKey(key)) {
          if (cat.id != null) {
            oldIdToNewId[cat.id!] = existingByKey[key]!;
          }
          continue;
        }
        final map = cat.copyWith(id: null).toMap()..remove('id');
        final newId = await txn.insert('categories', map);
        insertedCategories++;
        existingByKey[key] = newId;
        if (cat.id != null) {
          oldIdToNewId[cat.id!] = newId;
        }
      }

      var insertedTransactions = 0;
      for (final tx in transactions) {
        final mappedCategoryId =
            tx.categoryId != null ? oldIdToNewId[tx.categoryId!] : null;
        final map = tx
            .copyWith(
              id: null,
              categoryId: mappedCategoryId,
              clearCategory: mappedCategoryId == null,
            )
            .toMap()
          ..remove('id');
        await txn.insert('transactions', map);
        insertedTransactions++;
      }

      return (
        categoriesCount: insertedCategories,
        transactionsCount: insertedTransactions,
      );
    });
  }
}
