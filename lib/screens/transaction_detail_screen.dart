import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../utils/category_icons.dart';
import '../utils/currency_formatter.dart';
import '../widgets/receipt_gallery_image.dart';
import 'transaction_form_screen.dart';

class TransactionDetailScreen extends StatelessWidget {
  final TransactionModel transaction;

  const TransactionDetailScreen({
    super.key,
    required this.transaction,
  });

  Future<void> _confirmDelete(BuildContext context) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteTxDialogTitle),
        content: Text(s.deleteTxDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.cancel),
          ),
          FilledButton(
            style: FilledButton.styleFrom(
              backgroundColor: Theme.of(ctx).colorScheme.error,
            ),
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.delete),
          ),
        ],
      ),
    );

    if (confirmed == true && context.mounted && transaction.id != null) {
      await context.read<MoneyProvider>().deleteTransaction(transaction.id!);
      if (context.mounted) Navigator.of(context).pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;

    final liveTx =
        provider.findTransactionById(transaction.id) ?? transaction;
    final category = provider.categoryById(liveTx.categoryId);
    final isIncome = liveTx.type == TransactionType.income;
    final amountColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final catColor = Color(category?.colorValue ?? 0xFF607D8B);

    return Scaffold(
      appBar: AppBar(
        title: Text(s.detailTitle),
        actions: [
          IconButton(
            tooltip: s.edit,
            icon: const Icon(Icons.edit_outlined),
            onPressed: () {
              Navigator.of(context).push(
                MaterialPageRoute<void>(
                  builder: (_) => TransactionFormScreen(existing: liveTx),
                ),
              );
            },
          ),
          IconButton(
            tooltip: s.delete,
            icon: const Icon(Icons.delete_outline_rounded),
            onPressed: () => _confirmDelete(context),
          ),
        ],
      ),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(18),
            ),
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Column(
                children: [
                  CircleAvatar(
                    radius: 28,
                    backgroundColor: catColor.withValues(alpha: 0.16),
                    child: Icon(
                      CategoryIcons.fromKey(category?.iconKey ?? 'category'),
                      color: catColor,
                      size: 28,
                    ),
                  ),
                  const SizedBox(height: 12),
                  Text(
                    liveTx.title,
                    style: theme.textTheme.titleLarge?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                    textAlign: TextAlign.center,
                  ),
                  const SizedBox(height: 6),
                  Text(
                    CurrencyFormatter.formatSignedIdr(
                      liveTx.amount,
                      isIncome: isIncome,
                    ),
                    style: theme.textTheme.headlineMedium?.copyWith(
                      fontWeight: FontWeight.bold,
                      color: amountColor,
                    ),
                  ),
                  const SizedBox(height: 10),
                  Chip(
                    label: Text(s.typeLabel(liveTx.type)),
                    backgroundColor: amountColor.withValues(alpha: 0.12),
                    labelStyle: TextStyle(
                      color: amountColor,
                      fontWeight: FontWeight.w600,
                    ),
                    side: BorderSide.none,
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 16),
          Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(16),
            ),
            child: Column(
              children: [
                ListTile(
                  leading: const Icon(Icons.category_outlined),
                  title: Text(s.categoryLabel),
                  trailing: Text(
                    category != null
                        ? s.categoryDisplayName(category.name)
                        : s.uncategorized,
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                const Divider(height: 1, indent: 16, endIndent: 16),
                ListTile(
                  leading: const Icon(Icons.calendar_today_outlined),
                  title: Text(s.dateLabel),
                  trailing: Text(
                    s.formatShortDate(liveTx.date),
                    style: theme.textTheme.bodyMedium?.copyWith(
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                if (liveTx.note != null && liveTx.note!.trim().isNotEmpty) ...[
                  const Divider(height: 1, indent: 16, endIndent: 16),
                  ListTile(
                    leading: const Icon(Icons.notes_rounded),
                    title: Text(s.noteLabel),
                    subtitle: Padding(
                      padding: const EdgeInsets.only(top: 4),
                      child: Text(liveTx.note!),
                    ),
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 16),
          Text(
            s.receiptSectionTitle,
            style: theme.textTheme.titleSmall?.copyWith(
              fontWeight: FontWeight.bold,
            ),
          ),
          const SizedBox(height: 8),
          if (liveTx.hasReceipt)
            ReceiptGalleryImage(
              galleryAssetId: liveTx.receiptGalleryId!,
              height: 260,
            )
          else
            Container(
              padding: const EdgeInsets.all(20),
              decoration: BoxDecoration(
                color: theme.colorScheme.surfaceContainerLow,
                borderRadius: BorderRadius.circular(14),
                border: Border.all(color: theme.colorScheme.outlineVariant),
              ),
              child: Row(
                children: [
                  Icon(
                    Icons.receipt_long_outlined,
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      s.noReceiptLinked,
                      style: theme.textTheme.bodySmall?.copyWith(
                        color: theme.colorScheme.onSurfaceVariant,
                      ),
                    ),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }
}
