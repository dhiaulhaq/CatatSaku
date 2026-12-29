import '../l10n/app_strings.dart';
import '../models/calculator_item.dart';
import '../models/transaction_type.dart';
import 'currency_formatter.dart';

class CalculatorShareFormatter {
  static String format({
    required List<CalculatorItem> items,
    required Map<int, String> categoryNames,
    String? sessionTitle,
    AppStrings strings = const AppStrings(AppLanguage.id),
  }) {
    if (items.isEmpty) return '';

    final totalExpense = items
        .where((i) => i.type == TransactionType.expense)
        .fold<int>(0, (sum, i) => sum + i.amount);
    final totalIncome = items
        .where((i) => i.type == TransactionType.income)
        .fold<int>(0, (sum, i) => sum + i.amount);

    final hasExpense = items.any((i) => i.type == TransactionType.expense);
    final hasIncome = items.any((i) => i.type == TransactionType.income);
    final isMixed = hasExpense && hasIncome;

    final headerTitle = isMixed
        ? strings.shareHeaderMixed
        : hasIncome
            ? strings.shareHeaderIncome
            : strings.shareHeaderExpense;

    final buffer = StringBuffer();
    buffer.writeln('*$headerTitle*');

    final trimmedSession = sessionTitle?.trim() ?? '';
    if (trimmedSession.isNotEmpty) {
      buffer.writeln('${strings.shareTitlePrefix}: $trimmedSession');
    }

    final sortedDates = items.map((e) => e.date).toList()..sort();
    if (sortedDates.isNotEmpty) {
      final firstDate = strings.formatShortDate(sortedDates.first);
      final lastDate = strings.formatShortDate(sortedDates.last);
      buffer.writeln(
        firstDate == lastDate
            ? '${strings.shareDatePrefix}: $firstDate'
            : '${strings.sharePeriodPrefix}: $firstDate – $lastDate',
      );
    }

    buffer.writeln();

    for (var idx = 0; idx < items.length; idx++) {
      final item = items[idx];
      final rawCatName = item.categoryId != null
          ? categoryNames[item.categoryId!]
          : null;
      final catName = rawCatName != null
          ? strings.categoryDisplayName(rawCatName)
          : strings.uncategorized;

      final title = item.title.trim().isNotEmpty
          ? item.title.trim()
          : (rawCatName != null
              ? catName
              : strings.typeLabel(item.type));
      final dateStr = strings.formatShortDate(item.date);

      buffer.writeln('${idx + 1}. $title ($dateStr)');
      if (isMixed) {
        buffer.writeln(
          '   ${strings.shareTypePrefix}: ${strings.typeLabel(item.type)}',
        );
      }
      buffer.writeln('   ${strings.shareCategoryPrefix}: $catName');
      buffer.writeln(
        '   ${strings.shareAmountPrefix}: ${isMixed ? CurrencyFormatter.formatSignedIdr(item.amount, isIncome: item.type == TransactionType.income) : CurrencyFormatter.formatIdr(item.amount)}',
      );
      if (item.note.trim().isNotEmpty) {
        buffer.writeln('   ${strings.shareNotePrefix}: ${item.note.trim()}');
      }
      buffer.writeln();
    }

    buffer.writeln('──────────────────────');
    buffer.writeln('${strings.shareTotalItems}: ${items.length}');
    if (hasExpense) {
      buffer.writeln(
        '${strings.shareTotalExpense}: ${CurrencyFormatter.formatIdr(totalExpense)}',
      );
    }
    if (hasIncome) {
      buffer.writeln(
        '${strings.shareTotalIncome}: ${CurrencyFormatter.formatIdr(totalIncome)}',
      );
    }
    if (isMixed) {
      final net = totalIncome - totalExpense;
      final prefix = net >= 0 ? '' : '-';
      buffer.writeln(
        '${strings.shareNetDiff}: $prefix${CurrencyFormatter.formatIdr(net.abs())}',
      );
    }

    return buffer.toString().trimRight();
  }
}
