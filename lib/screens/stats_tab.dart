import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../widgets/category_pie_chart.dart';

class StatsTab extends StatefulWidget {
  const StatsTab({super.key});

  @override
  State<StatsTab> createState() => _StatsTabState();
}

class _StatsTabState extends State<StatsTab> {
  TransactionType _selectedType = TransactionType.expense;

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
      helpText: s.pickStatsDateRangeTitle,
      saveText: s.apply,
      cancelText: s.cancel,
    );

    if (picked != null && mounted) {
      await provider.setDateRange(picked.start, picked.end);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;
    final items = provider.breakdownFor(_selectedType);
    final total = _selectedType == TransactionType.expense
        ? provider.totalExpense
        : provider.totalIncome;

    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
      children: [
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
                  child: Text(
                    provider.activePeriodLabel,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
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
        const SizedBox(height: 14),
        SegmentedButton<TransactionType>(
          segments: [
            ButtonSegment(
              value: TransactionType.expense,
              label: Text(s.expense),
              icon: const Icon(Icons.arrow_upward_rounded),
            ),
            ButtonSegment(
              value: TransactionType.income,
              label: Text(s.income),
              icon: const Icon(Icons.arrow_downward_rounded),
            ),
          ],
          selected: {_selectedType},
          onSelectionChanged: (sel) =>
              setState(() => _selectedType = sel.first),
        ),
        const SizedBox(height: 18),
        CategoryPieChart(
          items: items,
          totalAmount: total,
          emptyLabel: _selectedType == TransactionType.expense
              ? s.emptyExpenseStats
              : s.emptyIncomeStats,
        ),
      ],
    );
  }
}
