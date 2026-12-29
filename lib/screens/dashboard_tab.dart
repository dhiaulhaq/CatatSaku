import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../utils/category_icons.dart';
import '../utils/currency_formatter.dart';
import '../widgets/summary_card.dart';
import 'transaction_detail_screen.dart';
import 'transaction_form_screen.dart';

class DashboardTab extends StatefulWidget {
  const DashboardTab({super.key});

  @override
  State<DashboardTab> createState() => _DashboardTabState();
}

class _DashboardTabState extends State<DashboardTab> {
  final _searchController = TextEditingController();

  @override
  void dispose() {
    _searchController.dispose();
    super.dispose();
  }

  Future<void> _pickDateRange(MoneyProvider provider) async {
    final s = provider.strings;
    final now = DateTime.now();
    final initialRange = provider.isCustomDateRange
        ? DateTimeRange(start: provider.rangeStart!, end: provider.rangeEnd!)
        : DateTimeRange(
            start: DateTime(
              provider.selectedMonth.year,
              provider.selectedMonth.month,
              1,
            ),
            end: DateTime(
              provider.selectedMonth.year,
              provider.selectedMonth.month + 1,
              0,
            ),
          );

    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(2015),
      lastDate: DateTime(now.year + 2, 12, 31),
      initialDateRange: initialRange,
      helpText: s.pickDateRangeTitle,
      saveText: s.apply,
      cancelText: s.cancel,
    );

    if (picked != null && mounted) {
      await provider.setDateRange(picked.start, picked.end);
    }
  }

  Map<String, List<TransactionModel>> _groupByDate(
    List<TransactionModel> transactions,
    AppStrings s,
  ) {
    final grouped = <String, List<TransactionModel>>{};
    for (final tx in transactions) {
      final key = s.formatShortDate(tx.date);
      grouped.putIfAbsent(key, () => []).add(tx);
    }
    return grouped;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;

    if (_searchController.text != provider.searchQuery &&
        provider.searchQuery.isEmpty) {
      _searchController.clear();
    }

    final transactions = provider.filteredTransactions;
    final grouped = _groupByDate(transactions, s);

    return RefreshIndicator(
      onRefresh: provider.refresh,
      child: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 100),
        children: [
          // Month selector + Custom Date Range button
          Row(
            children: [
              IconButton.filledTonal(
                tooltip: s.prevMonthTooltip,
                onPressed: provider.previousMonth,
                icon: const Icon(Icons.chevron_left_rounded),
              ),
              Expanded(
                child: InkWell(
                  borderRadius: BorderRadius.circular(12),
                  onTap: () => _pickDateRange(provider),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 8,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        Text(
                          provider.activePeriodLabel,
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        if (provider.isCustomDateRange)
                          Text(
                            s.dateRangeFilterActive,
                            style: theme.textTheme.labelSmall?.copyWith(
                              color: theme.colorScheme.primary,
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
              ),
              IconButton.filledTonal(
                tooltip: s.nextMonthTooltip,
                onPressed: provider.nextMonth,
                icon: const Icon(Icons.chevron_right_rounded),
              ),
              const SizedBox(width: 6),
              IconButton.filledTonal(
                tooltip: s.dateRangeFilterTooltip,
                style: provider.isCustomDateRange
                    ? IconButton.styleFrom(
                        backgroundColor: theme.colorScheme.primary,
                        foregroundColor: theme.colorScheme.onPrimary,
                      )
                    : null,
                onPressed: () => _pickDateRange(provider),
                icon: const Icon(Icons.date_range_rounded),
              ),
            ],
          ),

          if (provider.isCustomDateRange) ...[
            const SizedBox(height: 8),
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                avatar: const Icon(Icons.date_range_rounded, size: 16),
                label: Text(provider.activePeriodLabel),
                deleteIcon: const Icon(Icons.close_rounded, size: 16),
                onDeleted: provider.clearDateRange,
                onPressed: () => _pickDateRange(provider),
              ),
            ),
          ],

          const SizedBox(height: 12),

          // Summary Card (adapts to selected month OR custom date range)
          if (!provider.isSearching) ...[
            SummaryCard(
              title: provider.isCustomDateRange
                  ? s.balanceSelectedRange
                  : s.balanceThisMonth,
              totalIncome: provider.totalIncome,
              totalExpense: provider.totalExpense,
              netBalance: provider.netBalance,
            ),
            const SizedBox(height: 14),

            // Quick Scan Actions Row
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionFormScreen(
                            initialScanSource: ReceiptScanSource.camera,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(s.photoReceiptBtn),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: () {
                      Navigator.of(context).push(
                        MaterialPageRoute<void>(
                          builder: (_) => const TransactionFormScreen(
                            initialScanSource: ReceiptScanSource.gallery,
                          ),
                        ),
                      );
                    },
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: Text(s.galleryReceiptBtn),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 14),
          ],

          // Global Search (across ALL dates, months, and years)
          TextField(
            controller: _searchController,
            onChanged: provider.setSearchQuery,
            decoration: InputDecoration(
              hintText: s.searchHint,
              prefixIcon: const Icon(Icons.search_rounded),
              suffixIcon: provider.searchQuery.isNotEmpty
                  ? IconButton(
                      icon: const Icon(Icons.clear_rounded),
                      onPressed: () {
                        _searchController.clear();
                        provider.setSearchQuery('');
                      },
                    )
                  : null,
              isDense: true,
              border: OutlineInputBorder(
                borderRadius: BorderRadius.circular(14),
              ),
            ),
          ),

          if (provider.isSearching) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 8),
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer.withValues(alpha: 0.45),
                borderRadius: BorderRadius.circular(10),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.manage_search_rounded,
                    size: 18,
                    color: theme.colorScheme.primary,
                  ),
                  const SizedBox(width: 8),
                  Expanded(
                    child: Text(
                      provider.isSearchingLoading
                          ? s.searchingAllHistory
                          : s.searchResultsCount(transactions.length),
                      style: theme.textTheme.bodySmall?.copyWith(
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],

          const SizedBox(height: 10),
          Row(
            children: [
              FilterChip(
                label: Text(s.all),
                selected: provider.filterType == null,
                onSelected: (_) => provider.setFilterType(null),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text(s.expense),
                selected: provider.filterType == TransactionType.expense,
                onSelected: (_) =>
                    provider.setFilterType(TransactionType.expense),
              ),
              const SizedBox(width: 8),
              FilterChip(
                label: Text(s.income),
                selected: provider.filterType == TransactionType.income,
                onSelected: (_) =>
                    provider.setFilterType(TransactionType.income),
              ),
            ],
          ),
          const SizedBox(height: 12),

          if (provider.isLoading || provider.isSearchingLoading)
            const Padding(
              padding: EdgeInsets.symmetric(vertical: 48),
              child: Center(child: CircularProgressIndicator()),
            )
          else if (provider.errorMessage != null)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 32),
              child: Center(
                child: Text(
                  provider.errorMessage!,
                  style: TextStyle(color: theme.colorScheme.error),
                ),
              ),
            )
          else if (transactions.isEmpty)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 40),
              child: Column(
                children: [
                  Icon(
                    provider.isSearching
                        ? Icons.search_off_rounded
                        : Icons.account_balance_wallet_outlined,
                    size: 58,
                    color: theme.colorScheme.outline,
                  ),
                  const SizedBox(height: 12),
                  Text(
                    provider.isSearching
                        ? s.emptySearchTitle
                        : provider.isCustomDateRange
                            ? s.emptyRangeTitle
                            : s.emptyMonthTitle,
                    style: theme.textTheme.titleMedium,
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 4),
                  Text(
                    provider.isSearching
                        ? s.emptySearchSubtitle
                        : s.emptyListSubtitle,
                    style: theme.textTheme.bodySmall?.copyWith(
                      color: theme.colorScheme.onSurfaceVariant,
                    ),
                    textAlign: TextAlign.center,
                  ),
                ],
              ),
            )
          else
            ...grouped.entries.map((entry) {
              return Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 10, 4, 6),
                    child: Text(
                      entry.key,
                      style: theme.textTheme.labelLarge?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  ...entry.value.map(
                    (tx) => _TransactionTile(
                      tx: tx,
                      showFullDateInSubtitle: provider.isSearching,
                    ),
                  ),
                ],
              );
            }),
        ],
      ),
    );
  }
}

class _TransactionTile extends StatelessWidget {
  final TransactionModel tx;
  final bool showFullDateInSubtitle;

  const _TransactionTile({
    required this.tx,
    this.showFullDateInSubtitle = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.read<MoneyProvider>();
    final s = AppStrings.of(context);
    final category = provider.categoryById(tx.categoryId);
    final isIncome = tx.type == TransactionType.income;
    final catColor = Color(category?.colorValue ?? 0xFF607D8B);
    final amountColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final catName = category != null
        ? s.categoryDisplayName(category.name)
        : s.uncategorized;

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 8),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      child: ListTile(
        onTap: () {
          Navigator.of(context).push(
            MaterialPageRoute<void>(
              builder: (_) => TransactionDetailScreen(transaction: tx),
            ),
          );
        },
        leading: CircleAvatar(
          backgroundColor: catColor.withValues(alpha: 0.16),
          child: Icon(
            CategoryIcons.fromKey(category?.iconKey ?? 'category'),
            color: catColor,
            size: 20,
          ),
        ),
        title: Row(
          children: [
            Expanded(
              child: Text(
                tx.title,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
            ),
            if (tx.hasReceipt) ...[
              const SizedBox(width: 4),
              Icon(
                Icons.receipt_long_rounded,
                size: 16,
                color: theme.colorScheme.primary,
              ),
            ],
          ],
        ),
        subtitle: Text(
          showFullDateInSubtitle
              ? '${s.formatShortDate(tx.date)} • $catName'
              : catName,
          maxLines: 1,
          overflow: TextOverflow.ellipsis,
          style: theme.textTheme.bodySmall?.copyWith(
            color: theme.colorScheme.onSurfaceVariant,
          ),
        ),
        trailing: Text(
          CurrencyFormatter.formatSignedIdr(tx.amount, isIncome: isIncome),
          style: theme.textTheme.bodyMedium?.copyWith(
            fontWeight: FontWeight.bold,
            color: amountColor,
          ),
        ),
      ),
    );
  }
}
