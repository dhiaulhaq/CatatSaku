import 'package:material_ui/material_ui.dart';

import '../data/app_database.dart';
import '../l10n/app_strings.dart';
import '../models/category_model.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';

class CategoryBreakdown {
  final CategoryModel? category;
  final String label;
  final int colorValue;
  final int totalAmount;
  final int transactionCount;
  final double percentage;

  const CategoryBreakdown({
    required this.category,
    required this.label,
    required this.colorValue,
    required this.totalAmount,
    required this.transactionCount,
    required this.percentage,
  });
}

class MoneyProvider extends ChangeNotifier {
  static const String _themeSettingKey = 'theme_mode';
  static const String _languageSettingKey = 'language_code';

  final AppDatabase _db;

  MoneyProvider({AppDatabase? database}) : _db = database ?? AppDatabase.instance;

  DateTime _selectedMonth = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime? _rangeStart;
  DateTime? _rangeEnd;
  TransactionType? _filterType;
  String _searchQuery = '';
  ThemeMode _themeMode = ThemeMode.system;
  AppLanguage _language = AppLanguage.id;

  List<CategoryModel> _categories = const [];
  List<TransactionModel> _periodTransactions = const [];
  List<TransactionModel> _globalSearchResults = const [];
  bool _isLoading = false;
  bool _isSearchingRemote = false;
  String? _errorMessage;

  DateTime get selectedMonth => _selectedMonth;
  DateTime? get rangeStart => _rangeStart;
  DateTime? get rangeEnd => _rangeEnd;
  bool get isCustomDateRange => _rangeStart != null && _rangeEnd != null;
  TransactionType? get filterType => _filterType;
  String get searchQuery => _searchQuery;
  bool get isSearching => _searchQuery.trim().isNotEmpty;
  ThemeMode get themeMode => _themeMode;
  AppLanguage get language => _language;
  Locale get locale => _language.locale;
  AppStrings get strings => AppStrings(_language);

  List<CategoryModel> get categories => _categories;
  List<TransactionModel> get monthTransactions => _periodTransactions;
  bool get isLoading => _isLoading;
  bool get isSearchingLoading => _isSearchingRemote;
  String? get errorMessage => _errorMessage;

  String get activePeriodLabel {
    final s = strings;
    if (isCustomDateRange) {
      return '${s.formatShortDate(_rangeStart!)} – ${s.formatShortDate(_rangeEnd!)}';
    }
    return s.formatMonthYear(_selectedMonth);
  }

  List<CategoryModel> categoriesByType(TransactionType type) {
    return _categories.where((c) => c.type == type).toList();
  }

  CategoryModel? categoryById(int? id) {
    if (id == null) return null;
    for (final c in _categories) {
      if (c.id == id) return c;
    }
    return null;
  }

  CategoryModel? findCategoryByHint(String? hint, TransactionType type) {
    if (hint == null || hint.trim().isEmpty) return null;
    final lower = hint.trim().toLowerCase();
    for (final c in categoriesByType(type)) {
      if (c.name.toLowerCase() == lower ||
          c.name.toLowerCase().contains(lower)) {
        return c;
      }
    }
    return null;
  }

  /// Looks up a live transaction across both period list and global search results.
  TransactionModel? findTransactionById(int? id) {
    if (id == null) return null;
    for (final t in _periodTransactions) {
      if (t.id == id) return t;
    }
    for (final t in _globalSearchResults) {
      if (t.id == id) return t;
    }
    return null;
  }

  /// Transactions currently displayed on Dashboard:
  /// - When searching: global matches across ALL dates/months/years (filtered by type if chosen).
  /// - Otherwise: transactions in the active month OR custom date range (filtered by type if chosen).
  List<TransactionModel> get filteredTransactions {
    final source = isSearching ? _globalSearchResults : _periodTransactions;
    if (_filterType == null) return source;
    return source.where((tx) => tx.type == _filterType).toList();
  }

  int get totalIncome => _periodTransactions
      .where((t) => t.type == TransactionType.income)
      .fold(0, (sum, t) => sum + t.amount);

  int get totalExpense => _periodTransactions
      .where((t) => t.type == TransactionType.expense)
      .fold(0, (sum, t) => sum + t.amount);

  int get netBalance => totalIncome - totalExpense;

  List<CategoryBreakdown> breakdownFor(TransactionType type) {
    final matching = _periodTransactions.where((t) => t.type == type).toList();
    final grandTotal = matching.fold<int>(0, (sum, t) => sum + t.amount);
    if (grandTotal == 0) return const [];

    final grouped = <int?, List<TransactionModel>>{};
    for (final tx in matching) {
      grouped.putIfAbsent(tx.categoryId, () => []).add(tx);
    }

    final result = <CategoryBreakdown>[];
    for (final entry in grouped.entries) {
      final cat = categoryById(entry.key);
      final sum = entry.value.fold<int>(0, (acc, t) => acc + t.amount);
      result.add(
        CategoryBreakdown(
          category: cat,
          label: cat != null
              ? strings.categoryDisplayName(cat.name)
              : strings.uncategorized,
          colorValue: cat?.colorValue ?? 0xFF78909C,
          totalAmount: sum,
          transactionCount: entry.value.length,
          percentage: (sum / grandTotal) * 100.0,
        ),
      );
    }

    result.sort((a, b) => b.totalAmount.compareTo(a.totalAmount));
    return result;
  }

  Future<void> init() async {
    await refresh();
  }

  Future<void> refresh() async {
    _isLoading = true;
    _errorMessage = null;
    notifyListeners();

    try {
      final txFuture = isCustomDateRange
          ? _db.getTransactionsByDateRange(_rangeStart!, _rangeEnd!)
          : _db.getTransactionsByMonth(
              _selectedMonth.year,
              _selectedMonth.month,
            );

      final results = await Future.wait([
        _db.getCategories(),
        txFuture,
        _db.getSetting(_themeSettingKey),
        _db.getSetting(_languageSettingKey),
      ]);

      _categories = results[0] as List<CategoryModel>;
      _periodTransactions = results[1] as List<TransactionModel>;
      _themeMode = _parseThemeMode(results[2] as String?);
      _language = AppLanguage.fromCode(results[3] as String?);

      if (isSearching) {
        _globalSearchResults = await _db.searchAllTransactions(_searchQuery);
      } else {
        _globalSearchResults = const [];
      }
    } catch (e) {
      _errorMessage = 'Gagal memuat data lokal: $e';
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> setThemeMode(ThemeMode mode) async {
    _themeMode = mode;
    notifyListeners();
    await _db.setSetting(_themeSettingKey, _serializeThemeMode(mode));
  }

  Future<void> setLanguage(AppLanguage lang) async {
    _language = lang;
    notifyListeners();
    await _db.setSetting(_languageSettingKey, lang.code);
  }

  static ThemeMode _parseThemeMode(String? raw) {
    return switch (raw) {
      'light' => ThemeMode.light,
      'dark' => ThemeMode.dark,
      _ => ThemeMode.system,
    };
  }

  static String _serializeThemeMode(ThemeMode mode) {
    return switch (mode) {
      ThemeMode.light => 'light',
      ThemeMode.dark => 'dark',
      ThemeMode.system => 'system',
    };
  }

  Future<void> previousMonth() async {
    _rangeStart = null;
    _rangeEnd = null;
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month - 1);
    await refresh();
  }

  Future<void> nextMonth() async {
    _rangeStart = null;
    _rangeEnd = null;
    _selectedMonth = DateTime(_selectedMonth.year, _selectedMonth.month + 1);
    await refresh();
  }

  Future<void> selectMonth(DateTime month) async {
    _rangeStart = null;
    _rangeEnd = null;
    _selectedMonth = DateTime(month.year, month.month);
    await refresh();
  }

  Future<void> setDateRange(DateTime start, DateTime end) async {
    if (start.isAfter(end)) {
      _rangeStart = DateTime(end.year, end.month, end.day);
      _rangeEnd = DateTime(start.year, start.month, start.day);
    } else {
      _rangeStart = DateTime(start.year, start.month, start.day);
      _rangeEnd = DateTime(end.year, end.month, end.day);
    }
    await refresh();
  }

  Future<void> clearDateRange() async {
    if (!isCustomDateRange) return;
    _rangeStart = null;
    _rangeEnd = null;
    await refresh();
  }

  void setFilterType(TransactionType? type) {
    _filterType = type;
    notifyListeners();
  }

  Future<void> setSearchQuery(String query) async {
    _searchQuery = query;
    final trimmed = query.trim();
    if (trimmed.isEmpty) {
      _globalSearchResults = const [];
      _isSearchingRemote = false;
      notifyListeners();
      return;
    }

    _isSearchingRemote = true;
    notifyListeners();

    final results = await _db.searchAllTransactions(trimmed);
    // Ignore stale response if user typed something newer while awaiting SQLite.
    if (_searchQuery.trim() != trimmed) return;

    _globalSearchResults = results;
    _isSearchingRemote = false;
    notifyListeners();
  }

  Future<void> addTransaction(TransactionModel transaction) async {
    await _db.insertTransaction(transaction);
    if (!isCustomDateRange &&
        (transaction.date.year != _selectedMonth.year ||
            transaction.date.month != _selectedMonth.month)) {
      _selectedMonth = DateTime(transaction.date.year, transaction.date.month);
    }
    await refresh();
  }

  Future<int> addTransactionsBatch(List<TransactionModel> transactions) async {
    if (transactions.isEmpty) return 0;
    final inserted = await _db.insertTransactionsBatch(transactions);
    await refresh();
    return inserted;
  }

  Future<void> updateTransaction(TransactionModel transaction) async {
    await _db.updateTransaction(transaction);
    await refresh();
  }

  Future<void> deleteTransaction(int id) async {
    await _db.deleteTransaction(id);
    await refresh();
  }

  Future<void> addCategory(CategoryModel category) async {
    await _db.insertCategory(category);
    await refresh();
  }

  Future<void> updateCategory(CategoryModel category) async {
    await _db.updateCategory(category);
    await refresh();
  }

  Future<void> deleteCategory(int id) async {
    await _db.deleteCategory(id);
    await refresh();
  }

  Future<void> eraseAllData() async {
    await _db.eraseAllData();
    _searchQuery = '';
    _filterType = null;
    _rangeStart = null;
    _rangeEnd = null;
    _globalSearchResults = const [];
    await refresh();
  }
}
