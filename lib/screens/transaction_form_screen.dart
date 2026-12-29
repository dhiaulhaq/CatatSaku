import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/category_model.dart';
import '../models/parsed_receipt.dart';
import '../models/transaction_model.dart';
import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../services/gallery_receipt_service.dart';
import '../services/receipt_ocr_service.dart';
import '../utils/category_icons.dart';
import '../utils/currency_formatter.dart';
import '../widgets/gallery_picker_sheet.dart';
import '../widgets/receipt_gallery_image.dart';

enum ReceiptScanSource { camera, gallery }

class TransactionFormScreen extends StatefulWidget {
  final TransactionModel? existing;
  final ReceiptScanSource? initialScanSource;

  const TransactionFormScreen({
    super.key,
    this.existing,
    this.initialScanSource,
  });

  @override
  State<TransactionFormScreen> createState() => _TransactionFormScreenState();
}

class _TransactionFormScreenState extends State<TransactionFormScreen> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  final _titleController = TextEditingController();
  final _noteController = TextEditingController();

  final _galleryService = GalleryReceiptService();
  final _ocrService = ReceiptOcrService();

  late TransactionType _type;
  int? _selectedCategoryId;
  late DateTime _selectedDate;
  String? _receiptGalleryId;

  bool _isScanning = false;
  bool _isSaving = false;
  ParsedReceipt? _lastScanResult;

  bool get _isEditing => widget.existing != null;

  @override
  void initState() {
    super.initState();
    final tx = widget.existing;
    if (tx != null) {
      _type = tx.type;
      _amountController.text = CurrencyFormatter.formatPlain(tx.amount);
      _titleController.text = tx.title;
      _noteController.text = tx.note ?? '';
      _selectedCategoryId = tx.categoryId;
      _selectedDate = tx.date;
      _receiptGalleryId = tx.receiptGalleryId;
    } else {
      _type = TransactionType.expense;
      _selectedDate = DateTime.now();
    }

    WidgetsBinding.instance.addPostFrameCallback((_) {
      _ensureValidCategory();
      if (widget.initialScanSource != null) {
        _scanReceipt(widget.initialScanSource!);
      }
    });
  }

  @override
  void dispose() {
    _amountController.dispose();
    _titleController.dispose();
    _noteController.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  void _ensureValidCategory() {
    final provider = context.read<MoneyProvider>();
    final cats = provider.categoriesByType(_type);
    if (cats.isEmpty) {
      setState(() => _selectedCategoryId = null);
      return;
    }
    final exists = cats.any((c) => c.id == _selectedCategoryId);
    if (!exists) {
      setState(() => _selectedCategoryId = cats.first.id);
    }
  }

  Future<void> _scanReceipt(ReceiptScanSource source) async {
    if (_isScanning) return;
    setState(() => _isScanning = true);

    try {
      GalleryReceiptPickResult? picked;
      if (source == ReceiptScanSource.camera) {
        picked = await _galleryService.captureFromCameraAndSaveToGallery();
      } else {
        final asset = await GalleryPickerSheet.show(context);
        if (asset != null) {
          picked = await _galleryService.prepareGalleryAssetForScan(asset);
        }
      }

      if (picked == null) {
        if (mounted) setState(() => _isScanning = false);
        return;
      }

      final parsed = await _ocrService.scanReceiptFromFilePath(
        picked.scanFilePath,
      );

      if (!mounted) return;
      final provider = context.read<MoneyProvider>();
      final s = provider.strings;

      setState(() {
        _receiptGalleryId = picked!.galleryAssetId;
        _lastScanResult = parsed;
        _type = parsed.suggestedType;

        if (parsed.hasAmount) {
          _amountController.text = CurrencyFormatter.formatPlain(parsed.amount!);
        }
        if (parsed.merchantName != null &&
            parsed.merchantName!.trim().isNotEmpty) {
          _titleController.text = parsed.merchantName!;
        }
        if (parsed.date != null) {
          _selectedDate = parsed.date!;
        }

        final matchedCategory = provider.findCategoryByHint(
          parsed.suggestedCategoryHint,
          parsed.suggestedType,
        );
        if (matchedCategory != null) {
          _selectedCategoryId = matchedCategory.id;
        } else {
          final cats = provider.categoriesByType(_type);
          _selectedCategoryId = cats.isNotEmpty ? cats.first.id : null;
        }
        _isScanning = false;
      });

      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(
            parsed.hasAmount
                ? s.scanDetectedSnack(
                    CurrencyFormatter.formatIdr(parsed.amount!),
                    parsed.suggestedType,
                  )
                : s.scanNoAmountSnack,
          ),
        ),
      );
    } catch (e) {
      if (!mounted) return;
      final s = AppStrings.read(context);
      setState(() => _isScanning = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.scanFailedSnack(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: _selectedDate,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      setState(() {
        _selectedDate = DateTime(
          picked.year,
          picked.month,
          picked.day,
          _selectedDate.hour,
          _selectedDate.minute,
        );
      });
    }
  }

  Future<void> _save() async {
    if (!_formKey.currentState!.validate()) return;
    final s = AppStrings.read(context);
    final amount = CurrencyFormatter.parseDigits(_amountController.text);
    if (amount == null || amount <= 0) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.amountInvalidSnack)),
      );
      return;
    }

    setState(() => _isSaving = true);
    try {
      final now = DateTime.now();
      final provider = context.read<MoneyProvider>();
      final rawCatName = provider.categoryById(_selectedCategoryId)?.name;
      final titleText = _titleController.text.trim().isNotEmpty
          ? _titleController.text.trim()
          : (rawCatName != null
              ? s.categoryDisplayName(rawCatName)
              : s.typeLabel(_type));
      final noteText = _noteController.text.trim();

      if (_isEditing) {
        final updated = widget.existing!.copyWith(
          type: _type,
          amount: amount,
          categoryId: _selectedCategoryId,
          clearCategory: _selectedCategoryId == null,
          title: titleText,
          note: noteText.isEmpty ? null : noteText,
          clearNote: noteText.isEmpty,
          date: _selectedDate,
          receiptGalleryId: _receiptGalleryId,
          clearReceipt: _receiptGalleryId == null,
          updatedAt: now,
        );
        await provider.updateTransaction(updated);
      } else {
        final tx = TransactionModel(
          type: _type,
          amount: amount,
          categoryId: _selectedCategoryId,
          title: titleText,
          note: noteText.isEmpty ? null : noteText,
          date: _selectedDate,
          receiptGalleryId: _receiptGalleryId,
          createdAt: now,
          updatedAt: now,
        );
        await provider.addTransaction(tx);
      }

      if (!mounted) return;
      Navigator.of(context).pop(true);
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  void _formatAmountLive(String raw) {
    final parsed = CurrencyFormatter.parseDigits(raw);
    if (parsed == null) return;
    final formatted = CurrencyFormatter.formatPlain(parsed);
    if (formatted != raw) {
      _amountController.value = TextEditingValue(
        text: formatted,
        selection: TextSelection.collapsed(offset: formatted.length),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;
    final categories = provider.categoriesByType(_type);

    return Scaffold(
      appBar: AppBar(
        title: Text(_isEditing ? s.editTransactionTitle : s.addTransactionTitle),
        actions: [
          TextButton.icon(
            onPressed: _isSaving || _isScanning ? null : _save,
            icon: const Icon(Icons.check_rounded),
            label: Text(s.save),
          ),
        ],
      ),
      body: Stack(
        children: [
          Form(
            key: _formKey,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(16, 12, 16, 32),
              children: [
                _buildScannerCard(theme, s),
                const SizedBox(height: 16),

                if (_lastScanResult != null) ...[
                  _buildScanSummaryBanner(theme, _lastScanResult!, s),
                  const SizedBox(height: 16),
                ],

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
                  selected: {_type},
                  onSelectionChanged: (selection) {
                    setState(() {
                      _type = selection.first;
                    });
                    _ensureValidCategory();
                  },
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _amountController,
                  keyboardType: TextInputType.number,
                  inputFormatters: [FilteringTextInputFormatter.digitsOnly],
                  onChanged: _formatAmountLive,
                  style: theme.textTheme.headlineSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                  decoration: InputDecoration(
                    labelText: s.amountLabel,
                    prefixText: 'Rp ',
                    hintText: '0',
                    border: const OutlineInputBorder(),
                  ),
                  validator: (value) {
                    final parsed = CurrencyFormatter.parseDigits(value ?? '');
                    if (parsed == null || parsed <= 0) {
                      return s.amountRequiredError;
                    }
                    return null;
                  },
                ),
                const SizedBox(height: 14),

                TextFormField(
                  controller: _titleController,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: s.titleMerchantLabel,
                    hintText: s.titleMerchantHint,
                    prefixIcon: const Icon(Icons.storefront_outlined),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 14),

                InkWell(
                  onTap: _pickDate,
                  borderRadius: BorderRadius.circular(12),
                  child: InputDecorator(
                    decoration: InputDecoration(
                      labelText: s.transactionDateLabel,
                      prefixIcon: const Icon(Icons.calendar_today_outlined),
                      border: const OutlineInputBorder(),
                    ),
                    child: Row(
                      children: [
                        Text(s.formatShortDate(_selectedDate)),
                        const Spacer(),
                        const Icon(Icons.chevron_right_rounded),
                      ],
                    ),
                  ),
                ),
                const SizedBox(height: 16),

                Text(
                  s.categoryLabel,
                  style: theme.textTheme.titleSmall?.copyWith(
                    fontWeight: FontWeight.bold,
                  ),
                ),
                const SizedBox(height: 8),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: categories.map((CategoryModel cat) {
                    final selected = cat.id == _selectedCategoryId;
                    final color = Color(cat.colorValue);
                    return ChoiceChip(
                      selected: selected,
                      label: Text(s.categoryDisplayName(cat.name)),
                      avatar: Icon(
                        CategoryIcons.fromKey(cat.iconKey),
                        size: 18,
                        color: selected ? theme.colorScheme.onPrimary : color,
                      ),
                      selectedColor: color,
                      labelStyle: TextStyle(
                        color: selected ? Colors.white : null,
                        fontWeight: selected ? FontWeight.w600 : null,
                      ),
                      onSelected: (_) =>
                          setState(() => _selectedCategoryId = cat.id),
                    );
                  }).toList(),
                ),
                const SizedBox(height: 16),

                TextFormField(
                  controller: _noteController,
                  maxLines: 2,
                  textCapitalization: TextCapitalization.sentences,
                  decoration: InputDecoration(
                    labelText: s.noteOptionalLabel,
                    hintText: s.noteHint,
                    prefixIcon: const Icon(Icons.notes_rounded),
                    border: const OutlineInputBorder(),
                  ),
                ),
                const SizedBox(height: 24),

                FilledButton.icon(
                  onPressed: _isSaving || _isScanning ? null : _save,
                  style: FilledButton.styleFrom(
                    minimumSize: const Size.fromHeight(50),
                  ),
                  icon: _isSaving
                      ? const SizedBox(
                          width: 18,
                          height: 18,
                          child: CircularProgressIndicator(strokeWidth: 2),
                        )
                      : const Icon(Icons.save_rounded),
                  label: Text(
                    _isEditing ? s.saveChanges : s.saveTransaction,
                  ),
                ),
              ],
            ),
          ),
          if (_isScanning)
            Container(
              color: Colors.black.withValues(alpha: 0.45),
              child: Center(
                child: Card(
                  margin: const EdgeInsets.all(24),
                  child: Padding(
                    padding: const EdgeInsets.all(24),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        const CircularProgressIndicator(),
                        const SizedBox(height: 14),
                        Text(
                          s.scanningReceiptTitle,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        Text(
                          s.scanningReceiptSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
        ],
      ),
    );
  }

  Widget _buildScannerCard(ThemeData theme, AppStrings s) {
    return Card(
      elevation: 0,
      color: theme.colorScheme.secondaryContainer.withValues(alpha: 0.45),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(16)),
      child: Padding(
        padding: const EdgeInsets.all(14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(
                  Icons.document_scanner_rounded,
                  color: theme.colorScheme.primary,
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: Text(
                    s.autoScanCardTitle,
                    style: theme.textTheme.titleSmall?.copyWith(
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              ],
            ),
            const SizedBox(height: 4),
            Text(
              s.autoScanCardSubtitle,
              style: theme.textTheme.bodySmall?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
            ),
            const SizedBox(height: 12),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _isScanning
                        ? null
                        : () => _scanReceipt(ReceiptScanSource.camera),
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(s.cameraBtn),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.tonalIcon(
                    onPressed: _isScanning
                        ? null
                        : () => _scanReceipt(ReceiptScanSource.gallery),
                    icon: const Icon(Icons.photo_library_rounded, size: 18),
                    label: Text(s.fromGalleryBtn),
                  ),
                ),
              ],
            ),
            if (_receiptGalleryId != null) ...[
              const SizedBox(height: 12),
              ReceiptGalleryImage(
                galleryAssetId: _receiptGalleryId!,
                height: 150,
              ),
              Align(
                alignment: Alignment.centerRight,
                child: TextButton.icon(
                  onPressed: () {
                    setState(() {
                      _receiptGalleryId = null;
                      _lastScanResult = null;
                    });
                  },
                  icon: const Icon(Icons.link_off_rounded, size: 16),
                  label: Text(s.unlinkPhotoBtn),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _buildScanSummaryBanner(
    ThemeData theme,
    ParsedReceipt parsed,
    AppStrings s,
  ) {
    return ExpansionTile(
      tilePadding: const EdgeInsets.symmetric(horizontal: 12),
      childrenPadding: const EdgeInsets.fromLTRB(12, 0, 12, 12),
      collapsedBackgroundColor:
          theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
      backgroundColor: theme.colorScheme.primaryContainer.withValues(alpha: 0.4),
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
      collapsedShape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(12),
      ),
      leading: Icon(
        parsed.hasAmount
            ? Icons.auto_awesome_rounded
            : Icons.info_outline_rounded,
        color: theme.colorScheme.primary,
      ),
      title: Text(
        parsed.hasAmount ? s.formAutoFilledTitle : s.formManualAmountTitle,
        style: theme.textTheme.bodyMedium?.copyWith(fontWeight: FontWeight.w600),
      ),
      subtitle: Text(s.tapToViewReadText),
      children: [
        Container(
          width: double.infinity,
          padding: const EdgeInsets.all(10),
          decoration: BoxDecoration(
            color: theme.colorScheme.surface,
            borderRadius: BorderRadius.circular(8),
          ),
          child: SelectableText(
            parsed.rawText.isEmpty ? s.noTextRead : parsed.rawText,
            style: theme.textTheme.bodySmall?.copyWith(fontFamily: 'monospace'),
          ),
        ),
      ],
    );
  }
}
