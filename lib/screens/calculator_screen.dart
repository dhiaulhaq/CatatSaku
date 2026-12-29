import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';
import 'package:share_plus/share_plus.dart';

import '../l10n/app_strings.dart';
import '../models/calculator_item.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../services/gallery_receipt_service.dart';
import '../services/receipt_ocr_service.dart';
import '../utils/calculator_share_formatter.dart';
import '../utils/category_icons.dart';
import '../utils/currency_formatter.dart';
import '../widgets/gallery_picker_sheet.dart';
import '../widgets/receipt_gallery_image.dart';

class CalculatorScreen extends StatefulWidget {
  const CalculatorScreen({super.key});

  @override
  State<CalculatorScreen> createState() => _CalculatorScreenState();
}

class _CalculatorScreenState extends State<CalculatorScreen> {
  static const int maxBatchPhotos = 100;

  final _galleryService = GalleryReceiptService();
  final _ocrService = ReceiptOcrService();
  final _sessionTitleController = TextEditingController();

  final List<CalculatorItem> _items = [];
  int _idCounter = 0;

  bool _isProcessing = false;
  bool _cancelProcessingRequested = false;
  int _processedCount = 0;
  int _totalToProcess = 0;
  bool _isSaving = false;
  bool _hasSavedCurrentBatch = false;

  @override
  void dispose() {
    _sessionTitleController.dispose();
    _ocrService.dispose();
    super.dispose();
  }

  String _nextLocalId() =>
      'calc_${DateTime.now().microsecondsSinceEpoch}_${_idCounter++}';

  int get _totalExpense => _items
      .where((e) => e.type == TransactionType.expense)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get _totalIncome => _items
      .where((e) => e.type == TransactionType.income)
      .fold<int>(0, (sum, e) => sum + e.amount);

  int get _needsReviewCount => _items.where((e) => e.amount <= 0).length;

  int? _defaultCategoryId(MoneyProvider provider, TransactionType type) {
    final cats = provider.categoriesByType(type);
    return cats.isNotEmpty ? cats.first.id : null;
  }

  Future<void> _pickMultipleFromGallery() async {
    if (_isProcessing) return;
    final assets = await GalleryPickerSheet.showMulti(
      context,
      maxSelection: maxBatchPhotos,
    );
    if (assets.isEmpty || !mounted) return;

    final provider = context.read<MoneyProvider>();
    setState(() {
      _isProcessing = true;
      _cancelProcessingRequested = false;
      _processedCount = 0;
      _totalToProcess = assets.length;
    });

    final newlyParsed = <CalculatorItem>[];
    var failedCount = 0;
    var wasCancelled = false;

    try {
      for (final asset in assets) {
        if (!mounted || _cancelProcessingRequested) {
          wasCancelled = true;
          break;
        }
        try {
          final picked = await _galleryService.prepareGalleryAssetForScan(asset);
          if (!mounted || _cancelProcessingRequested) {
            wasCancelled = true;
            break;
          }
          if (picked == null) {
            failedCount++;
            continue;
          }

          final parsed = await _ocrService.scanReceiptFromFilePath(
            picked.scanFilePath,
          );
          if (!mounted || _cancelProcessingRequested) {
            wasCancelled = true;
            break;
          }

          final matchedCat = provider.findCategoryByHint(
            parsed.suggestedCategoryHint,
            parsed.suggestedType,
          );
          final catId = matchedCat?.id ??
              _defaultCategoryId(provider, parsed.suggestedType);

          newlyParsed.add(
            CalculatorItem(
              localId: _nextLocalId(),
              title: parsed.merchantName ?? '',
              amount: parsed.amount ?? 0,
              type: parsed.suggestedType,
              categoryId: catId,
              date: parsed.date ?? DateTime.now(),
              receiptGalleryId: picked.galleryAssetId,
              needsReview: !parsed.hasAmount,
            ),
          );
        } catch (_) {
          failedCount++;
        } finally {
          if (mounted) {
            setState(() => _processedCount++);
          }
        }
      }
    } finally {
      if (mounted) {
        final s = AppStrings.read(context);
        setState(() {
          if (!wasCancelled && newlyParsed.isNotEmpty) {
            _items.addAll(newlyParsed);
            _hasSavedCurrentBatch = false;
          }
          _isProcessing = false;
          _cancelProcessingRequested = false;
        });

        ScaffoldMessenger.of(context)
          ..hideCurrentSnackBar()
          ..showSnackBar(
            SnackBar(
              duration: const Duration(seconds: 2),
              content: Text(
                s.batchDoneSnack(
                  newlyParsed.length,
                  failedCount,
                  cancelled: wasCancelled,
                ),
              ),
            ),
          );
      }
    }
  }

  Future<void> _captureFromCamera() async {
    if (_isProcessing) return;
    setState(() {
      _isProcessing = true;
      _cancelProcessingRequested = false;
      _processedCount = 0;
      _totalToProcess = 1;
    });

    try {
      final picked = await _galleryService.captureFromCameraAndSaveToGallery();
      if (picked == null || _cancelProcessingRequested) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      final parsed = await _ocrService.scanReceiptFromFilePath(
        picked.scanFilePath,
      );
      if (!mounted || _cancelProcessingRequested) {
        if (mounted) setState(() => _isProcessing = false);
        return;
      }

      final provider = context.read<MoneyProvider>();
      final matchedCat = provider.findCategoryByHint(
        parsed.suggestedCategoryHint,
        parsed.suggestedType,
      );
      final catId =
          matchedCat?.id ?? _defaultCategoryId(provider, parsed.suggestedType);

      setState(() {
        _items.add(
          CalculatorItem(
            localId: _nextLocalId(),
            title: parsed.merchantName ?? '',
            amount: parsed.amount ?? 0,
            type: parsed.suggestedType,
            categoryId: catId,
            date: parsed.date ?? DateTime.now(),
            receiptGalleryId: picked.galleryAssetId,
            needsReview: !parsed.hasAmount,
          ),
        );
        _processedCount = 1;
        _hasSavedCurrentBatch = false;
        _isProcessing = false;
      });
    } catch (e) {
      if (!mounted) return;
      final s = AppStrings.read(context);
      setState(() => _isProcessing = false);
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.scanFailedSnack(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    }
  }

  void _addManualItem() {
    final provider = context.read<MoneyProvider>();
    setState(() {
      _items.add(
        CalculatorItem(
          localId: _nextLocalId(),
          title: '',
          amount: 0,
          type: TransactionType.expense,
          categoryId: _defaultCategoryId(provider, TransactionType.expense),
          date: DateTime.now(),
          needsReview: true,
        ),
      );
      _hasSavedCurrentBatch = false;
    });
  }

  void _removeItem(int index) {
    setState(() {
      _items.removeAt(index);
      _hasSavedCurrentBatch = false;
    });
  }

  void _markDirty() {
    setState(() {
      _hasSavedCurrentBatch = false;
    });
  }

  Future<void> _showUnifyCategorySheet() async {
    if (_items.isEmpty) return;
    final provider = context.read<MoneyProvider>();
    final s = AppStrings.read(context);
    final expenseCats = provider.categoriesByType(TransactionType.expense);
    final incomeCats = provider.categoriesByType(TransactionType.income);

    final chosen = await showModalBottomSheet<CategoryModel>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return DefaultTabController(
          length: 2,
          child: SizedBox(
            height: MediaQuery.of(ctx).size.height * 0.62,
            child: Column(
              children: [
                const SizedBox(height: 10),
                Container(
                  width: 40,
                  height: 4,
                  decoration: BoxDecoration(
                    color: Theme.of(ctx).colorScheme.outlineVariant,
                    borderRadius: BorderRadius.circular(2),
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(16, 12, 16, 4),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        s.unifyCategorySheetTitle,
                        style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                              fontWeight: FontWeight.bold,
                            ),
                      ),
                      const SizedBox(height: 2),
                      Text(
                        s.unifyCategorySheetSub(_items.length),
                        style: Theme.of(ctx).textTheme.bodySmall?.copyWith(
                              color: Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                      ),
                    ],
                  ),
                ),
                TabBar(
                  tabs: [
                    Tab(text: s.expense),
                    Tab(text: s.income),
                  ],
                ),
                Expanded(
                  child: TabBarView(
                    children: [
                      _buildCategoryChoiceList(ctx, expenseCats, s),
                      _buildCategoryChoiceList(ctx, incomeCats, s),
                    ],
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );

    if (chosen == null || !mounted) return;
    setState(() {
      for (final item in _items) {
        item.type = chosen.type;
        item.categoryId = chosen.id;
      }
      _hasSavedCurrentBatch = false;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(
            s.unifyCategoryAppliedSnack(
              _items.length,
              s.categoryDisplayName(chosen.name),
              chosen.type,
            ),
          ),
        ),
      );
  }

  Widget _buildCategoryChoiceList(
    BuildContext ctx,
    List<CategoryModel> categories,
    AppStrings s,
  ) {
    return ListView.builder(
      padding: const EdgeInsets.symmetric(vertical: 8),
      itemCount: categories.length,
      itemBuilder: (context, index) {
        final cat = categories[index];
        final color = Color(cat.colorValue);
        return ListTile(
          leading: CircleAvatar(
            backgroundColor: color.withValues(alpha: 0.16),
            child: Icon(
              CategoryIcons.fromKey(cat.iconKey),
              color: color,
              size: 20,
            ),
          ),
          title: Text(s.categoryDisplayName(cat.name)),
          onTap: () => Navigator.of(ctx).pop(cat),
        );
      },
    );
  }

  Future<void> _showUnifyTypeDialog() async {
    if (_items.isEmpty) return;
    final s = AppStrings.read(context);
    final chosenType = await showDialog<TransactionType>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.unifyTypeDialogTitle),
        content: Text(s.unifyTypeDialogBody(_items.length)),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(),
            child: Text(s.cancel),
          ),
          OutlinedButton.icon(
            onPressed: () => Navigator.of(ctx).pop(TransactionType.income),
            icon: const Icon(Icons.arrow_downward_rounded, size: 18),
            label: Text(s.allIncomeBtn),
          ),
          FilledButton.icon(
            onPressed: () => Navigator.of(ctx).pop(TransactionType.expense),
            icon: const Icon(Icons.arrow_upward_rounded, size: 18),
            label: Text(s.allExpenseBtn),
          ),
        ],
      ),
    );

    if (chosenType == null || !mounted) return;
    final provider = context.read<MoneyProvider>();
    final validCats = provider.categoriesByType(chosenType);
    final validIds = validCats.map((c) => c.id).toSet();
    final fallbackId = validCats.isNotEmpty ? validCats.first.id : null;

    setState(() {
      for (final item in _items) {
        item.type = chosenType;
        if (!validIds.contains(item.categoryId)) {
          item.categoryId = fallbackId;
        }
      }
      _hasSavedCurrentBatch = false;
    });

    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(s.unifyTypeAppliedSnack(_items.length, chosenType)),
        ),
      );
  }

  String _buildFormattedSummary(MoneyProvider provider) {
    final categoryNames = {
      for (final c in provider.categories)
        if (c.id != null) c.id!: c.name,
    };
    return CalculatorShareFormatter.format(
      items: _items,
      categoryNames: categoryNames,
      sessionTitle: _sessionTitleController.text,
      strings: provider.strings,
    );
  }

  Future<void> _copySummary() async {
    if (_items.isEmpty) return;
    final provider = context.read<MoneyProvider>();
    final s = provider.strings;
    final text = _buildFormattedSummary(provider);
    await Clipboard.setData(ClipboardData(text: text));
    if (!mounted) return;
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          duration: const Duration(seconds: 2),
          content: Text(s.copiedSnack),
        ),
      );
  }

  Future<void> _shareSummary() async {
    if (_items.isEmpty) return;
    final provider = context.read<MoneyProvider>();
    final s = provider.strings;
    final text = _buildFormattedSummary(provider);
    final subject = _sessionTitleController.text.trim().isNotEmpty
        ? '${_sessionTitleController.text.trim()} — CatatSaku'
        : s.shareHeaderMixed;

    await SharePlus.instance.share(
      ShareParams(text: text, subject: subject),
    );
  }

  Future<void> _saveAllToLedger() async {
    if (_items.isEmpty || _isSaving) return;
    final s = AppStrings.read(context);

    final validItems = _items.where((e) => e.isValidForSave).toList();
    if (validItems.isEmpty) {
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(content: Text(s.noValidAmountSnack)),
      );
      return;
    }

    final hasMissing = validItems.length < _items.length;
    final skipped = _items.length - validItems.length;

    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(
          hasMissing ? s.missingAmountDialogTitle : s.confirmSaveBatchTitle,
        ),
        content: Text(
          hasMissing
              ? s.missingAmountDialogBody(skipped, validItems.length)
              : s.confirmSaveBatchBody(validItems.length),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(hasMissing ? s.fillFirstBtn : s.noBtn),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(
              hasMissing
                  ? s.saveValidItemsBtn(validItems.length)
                  : s.yesSaveBtn,
            ),
          ),
        ],
      ),
    );
    if (confirmed != true || !mounted) return;

    setState(() => _isSaving = true);
    try {
      final provider = context.read<MoneyProvider>();
      final transactions = validItems.map((item) {
        final rawCatName = provider.categoryById(item.categoryId)?.name;
        final fallback = rawCatName != null
            ? s.categoryDisplayName(rawCatName)
            : s.typeLabel(item.type);
        return item.toTransaction(fallbackTitle: fallback);
      }).toList();

      final savedCount = await provider.addTransactionsBatch(transactions);
      if (!mounted) return;
      setState(() {
        _hasSavedCurrentBatch = true;
      });
      ScaffoldMessenger.of(context)
        ..hideCurrentSnackBar()
        ..showSnackBar(
          SnackBar(content: Text(s.savedBatchSnack(savedCount))),
        );
      Navigator.of(context).pop(true);
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(s.saveBatchErrorSnack(e)),
          backgroundColor: Theme.of(context).colorScheme.error,
        ),
      );
    } finally {
      if (mounted) setState(() => _isSaving = false);
    }
  }

  /// Cancels the current editing session and returns straight back to the initial empty state.
  Future<void> _cancelToInitialState() async {
    if (_items.isEmpty) return;

    // If user only added empty untouched manual row(s) or already saved, return immediately.
    final hasMeaningfulEdits = _items.any(
          (i) => i.amount > 0 || i.title.trim().isNotEmpty || i.hasReceipt,
        ) ||
        _sessionTitleController.text.trim().isNotEmpty;

    if (_hasSavedCurrentBatch || !hasMeaningfulEdits) {
      setState(() {
        _items.clear();
        _sessionTitleController.clear();
        _hasSavedCurrentBatch = false;
      });
      return;
    }

    final s = AppStrings.read(context);
    final ok = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.cancelCalcDialogTitle),
        content: Text(s.cancelCalcDialogBody),
        actions: [
          TextButton(
            onPressed: () => Navigator.of(ctx).pop(false),
            child: Text(s.keepEditingBtn),
          ),
          FilledButton(
            onPressed: () => Navigator.of(ctx).pop(true),
            child: Text(s.backToStartBtn),
          ),
        ],
      ),
    );
    if (ok == true && mounted) {
      setState(() {
        _items.clear();
        _sessionTitleController.clear();
        _hasSavedCurrentBatch = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          s.titleCalculator,
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        actions: _items.isNotEmpty && !_isProcessing
            ? [
                TextButton.icon(
                  onPressed: _cancelToInitialState,
                  iconAlignment: IconAlignment.end,
                  icon: const Icon(Icons.close_rounded, size: 18),
                  label: Text(s.cancelSessionBtn),
                ),
              ]
            : null,
      ),
      body: Stack(
        children: [
          if (_items.isEmpty)
            _buildEmptyState(theme, s)
          else
            Column(
              children: [
                Expanded(
                  child: CustomScrollView(
                    slivers: [
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
                        sliver: SliverToBoxAdapter(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              _buildLiveSummaryCard(theme, s),
                              const SizedBox(height: 12),

                              // Optional session title for share text
                              TextField(
                                controller: _sessionTitleController,
                                textCapitalization:
                                    TextCapitalization.sentences,
                                decoration: InputDecoration(
                                  labelText: s.sessionTitleLabel,
                                  hintText: s.sessionTitleHint,
                                  prefixIcon: const Icon(Icons.title_rounded),
                                  isDense: true,
                                  border: OutlineInputBorder(
                                    borderRadius: BorderRadius.circular(12),
                                  ),
                                ),
                              ),
                              const SizedBox(height: 12),

                              // Quick add toolbar
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    FilledButton.tonalIcon(
                                      onPressed: _isProcessing
                                          ? null
                                          : _pickMultipleFromGallery,
                                      icon: const Icon(
                                        Icons.insert_photo_rounded,
                                        size: 18,
                                      ),
                                      label: Text(s.addGalleryShortBtn),
                                    ),
                                    const SizedBox(width: 8),
                                    FilledButton.tonalIcon(
                                      onPressed: _isProcessing
                                          ? null
                                          : _captureFromCamera,
                                      icon: const Icon(
                                        Icons.camera_alt_rounded,
                                        size: 18,
                                      ),
                                      label: Text(s.addCameraShortBtn),
                                    ),
                                    const SizedBox(width: 8),
                                    OutlinedButton.icon(
                                      onPressed: _addManualItem,
                                      icon: const Icon(
                                        Icons.add_rounded,
                                        size: 18,
                                      ),
                                      label: Text(s.addManualShortBtn),
                                    ),
                                  ],
                                ),
                              ),
                              const SizedBox(height: 8),

                              // Unify Category & Unify Type horizontal scrollable row
                              SingleChildScrollView(
                                scrollDirection: Axis.horizontal,
                                child: Row(
                                  children: [
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.category_rounded,
                                        size: 16,
                                      ),
                                      label: Text(s.unifyCategoryBtn),
                                      onPressed: _showUnifyCategorySheet,
                                    ),
                                    const SizedBox(width: 8),
                                    ActionChip(
                                      avatar: const Icon(
                                        Icons.swap_vert_rounded,
                                        size: 16,
                                      ),
                                      label: Text(s.unifyTypeBtn),
                                      onPressed: _showUnifyTypeDialog,
                                    ),
                                  ],
                                ),
                              ),
                            ],
                          ),
                        ),
                      ),
                      // Lazy SliverList.builder keeps scrolling smooth even with 100 receipts!
                      SliverPadding(
                        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
                        sliver: SliverList.builder(
                          itemCount: _items.length,
                          itemBuilder: (context, i) {
                            final item = _items[i];
                            return _CalculatorItemCard(
                              key: ValueKey(item.localId),
                              index: i + 1,
                              item: item,
                              categories: provider.categoriesByType(item.type),
                              allCategoriesForType: provider.categoriesByType,
                              onChanged: _markDirty,
                              onRemove: () => _removeItem(i),
                            );
                          },
                        ),
                      ),
                    ],
                  ),
                ),
                _buildBottomActionBar(theme, s),
              ],
            ),

          if (_isProcessing)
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
                        const Icon(Icons.document_scanner_rounded, size: 36),
                        const SizedBox(height: 12),
                        Text(
                          s.processingBatchText(
                            _processedCount,
                            _totalToProcess,
                          ),
                          style: theme.textTheme.titleSmall?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                        const SizedBox(height: 12),
                        LinearProgressIndicator(
                          value: _totalToProcess > 0
                              ? (_processedCount / _totalToProcess)
                                  .clamp(0.0, 1.0)
                              : null,
                        ),
                        const SizedBox(height: 8),
                        Text(
                          s.scanningReceiptSubtitle,
                          style: theme.textTheme.bodySmall?.copyWith(
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          textAlign: TextAlign.center,
                        ),
                        const SizedBox(height: 14),
                        OutlinedButton.icon(
                          onPressed: _cancelProcessingRequested
                              ? null
                              : () {
                                  setState(
                                    () => _cancelProcessingRequested = true,
                                  );
                                },
                          icon: const Icon(Icons.close_rounded, size: 18),
                          label: Text(s.cancel),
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

  Widget _buildEmptyState(ThemeData theme, AppStrings s) {
    return Center(
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Container(
              width: 76,
              height: 76,
              decoration: BoxDecoration(
                color: theme.colorScheme.primaryContainer,
                shape: BoxShape.circle,
              ),
              child: Icon(
                Icons.calculate_rounded,
                size: 40,
                color: theme.colorScheme.primary,
              ),
            ),
            const SizedBox(height: 16),
            Text(
              s.calcHeroTitle,
              style: theme.textTheme.titleLarge?.copyWith(
                fontWeight: FontWeight.bold,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 8),
            Text(
              s.calcHeroBody,
              style: theme.textTheme.bodyMedium?.copyWith(
                color: theme.colorScheme.onSurfaceVariant,
              ),
              textAlign: TextAlign.center,
            ),
            const SizedBox(height: 24),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size.fromHeight(50),
              ),
              onPressed: _isProcessing ? null : _pickMultipleFromGallery,
              icon: const Icon(Icons.photo_library_rounded),
              label: Text(s.pickManyFromGalleryBtn),
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: FilledButton.tonalIcon(
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: _isProcessing ? null : _captureFromCamera,
                    icon: const Icon(Icons.camera_alt_rounded, size: 18),
                    label: Text(s.cameraBtn),
                  ),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: OutlinedButton.icon(
                    style: OutlinedButton.styleFrom(
                      minimumSize: const Size.fromHeight(46),
                    ),
                    onPressed: _addManualItem,
                    icon: const Icon(Icons.add_rounded, size: 18),
                    label: Text(s.manualBtn),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildLiveSummaryCard(ThemeData theme, AppStrings s) {
    final hasExpense = _items.any((e) => e.type == TransactionType.expense);
    final hasIncome = _items.any((e) => e.type == TransactionType.income);
    final isMixed = hasExpense && hasIncome;
    final net = _totalIncome - _totalExpense;

    final primaryLabel = s.calcSummaryLabel(
      isMixed: isMixed,
      hasIncome: hasIncome,
      count: _items.length,
    );

    final primaryValue = isMixed
        ? '${net >= 0 ? '' : '-'}${CurrencyFormatter.formatIdr(net.abs())}'
        : hasIncome
            ? CurrencyFormatter.formatIdr(_totalIncome)
            : CurrencyFormatter.formatIdr(_totalExpense);

    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        gradient: const LinearGradient(
          colors: [Color(0xFF0F766E), Color(0xFF115E59)],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
        borderRadius: BorderRadius.circular(18),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  primaryLabel,
                  style: const TextStyle(
                    color: Colors.white70,
                    fontSize: 13,
                    fontWeight: FontWeight.w500,
                  ),
                ),
              ),
              if (_needsReviewCount > 0)
                Container(
                  padding:
                      const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                  decoration: BoxDecoration(
                    color: const Color(0xFFF59E0B),
                    borderRadius: BorderRadius.circular(12),
                  ),
                  child: Text(
                    s.needsCheckBadge(_needsReviewCount),
                    style: const TextStyle(
                      color: Colors.black,
                      fontSize: 11,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
            ],
          ),
          const SizedBox(height: 4),
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              primaryValue,
              style: const TextStyle(
                color: Colors.white,
                fontSize: 26,
                fontWeight: FontWeight.bold,
              ),
            ),
          ),
          if (isMixed) ...[
            const SizedBox(height: 10),
            Row(
              children: [
                Expanded(
                  child: Text(
                    '${s.incomeShort}: ${CurrencyFormatter.formatIdr(_totalIncome)}',
                    style: const TextStyle(
                      color: Color(0xFF86EFAC),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
                Expanded(
                  child: Text(
                    '${s.expenseShort}: ${CurrencyFormatter.formatIdr(_totalExpense)}',
                    textAlign: TextAlign.end,
                    style: const TextStyle(
                      color: Color(0xFFFCA5A5),
                      fontSize: 12,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }

  Widget _buildBottomActionBar(ThemeData theme, AppStrings s) {
    final validCount = _items.where((e) => e.isValidForSave).length;
    return Container(
      padding: const EdgeInsets.fromLTRB(12, 10, 12, 12),
      decoration: BoxDecoration(
        color: theme.colorScheme.surface,
        border: Border(
          top: BorderSide(color: theme.colorScheme.outlineVariant),
        ),
      ),
      child: Row(
        children: [
          IconButton.outlined(
            tooltip: s.copyTooltip,
            onPressed: _copySummary,
            icon: const Icon(Icons.copy_rounded, size: 20),
          ),
          const SizedBox(width: 8),
          OutlinedButton.icon(
            onPressed: _shareSummary,
            icon: const Icon(Icons.share_rounded, size: 18),
            label: Text(s.shareBtn),
          ),
          const SizedBox(width: 8),
          Expanded(
            child: FilledButton.icon(
              onPressed: _isSaving || _hasSavedCurrentBatch
                  ? null
                  : _saveAllToLedger,
              icon: _isSaving
                  ? const SizedBox(
                      width: 16,
                      height: 16,
                      child: CircularProgressIndicator(strokeWidth: 2),
                    )
                  : Icon(
                      _hasSavedCurrentBatch
                          ? Icons.check_circle_rounded
                          : Icons.save_rounded,
                      size: 18,
                    ),
              label: Text(
                _hasSavedCurrentBatch
                    ? s.savedBtn
                    : s.saveCountBtn(validCount),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _CalculatorItemCard extends StatefulWidget {
  final int index;
  final CalculatorItem item;
  final List<CategoryModel> categories;
  final List<CategoryModel> Function(TransactionType) allCategoriesForType;
  final VoidCallback onChanged;
  final VoidCallback onRemove;

  const _CalculatorItemCard({
    super.key,
    required this.index,
    required this.item,
    required this.categories,
    required this.allCategoriesForType,
    required this.onChanged,
    required this.onRemove,
  });

  @override
  State<_CalculatorItemCard> createState() => _CalculatorItemCardState();
}

class _CalculatorItemCardState extends State<_CalculatorItemCard> {
  late final TextEditingController _titleController;
  late final TextEditingController _amountController;
  late final TextEditingController _noteController;

  @override
  void initState() {
    super.initState();
    _titleController = TextEditingController(text: widget.item.title);
    _amountController = TextEditingController(
      text: widget.item.amount > 0
          ? CurrencyFormatter.formatPlain(widget.item.amount)
          : '',
    );
    _noteController = TextEditingController(text: widget.item.note);
  }

  @override
  void dispose() {
    _titleController.dispose();
    _amountController.dispose();
    _noteController.dispose();
    super.dispose();
  }

  void _onAmountChanged(String raw) {
    final parsed = CurrencyFormatter.parseDigits(raw) ?? 0;
    widget.item.amount = parsed;
    widget.item.needsReview = parsed <= 0;

    if (parsed > 0) {
      final formatted = CurrencyFormatter.formatPlain(parsed);
      if (formatted != raw) {
        _amountController.value = TextEditingValue(
          text: formatted,
          selection: TextSelection.collapsed(offset: formatted.length),
        );
      }
    }
    widget.onChanged();
  }

  Future<void> _pickDate() async {
    final picked = await showDatePicker(
      context: context,
      initialDate: widget.item.date,
      firstDate: DateTime(2015),
      lastDate: DateTime.now().add(const Duration(days: 365)),
    );
    if (picked != null) {
      widget.item.date = DateTime(
        picked.year,
        picked.month,
        picked.day,
        widget.item.date.hour,
        widget.item.date.minute,
      );
      widget.onChanged();
    }
  }

  void _toggleType() {
    final nextType = widget.item.type == TransactionType.expense
        ? TransactionType.income
        : TransactionType.expense;
    final nextCats = widget.allCategoriesForType(nextType);
    widget.item.type = nextType;
    widget.item.categoryId = nextCats.isNotEmpty ? nextCats.first.id : null;
    widget.onChanged();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final s = AppStrings.of(context);
    final item = widget.item;
    final isIncome = item.type == TransactionType.income;
    final typeColor =
        isIncome ? const Color(0xFF16A34A) : const Color(0xFFDC2626);
    final missingAmount = item.amount <= 0;

    final validCategoryId =
        widget.categories.any((c) => c.id == item.categoryId)
            ? item.categoryId
            : (widget.categories.isNotEmpty ? widget.categories.first.id : null);

    return Card(
      elevation: 0,
      color: theme.colorScheme.surfaceContainerLow,
      margin: const EdgeInsets.only(bottom: 12),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(16),
        side: BorderSide(
          color: missingAmount
              ? const Color(0xFFF59E0B)
              : theme.colorScheme.outlineVariant.withValues(alpha: 0.6),
          width: missingAmount ? 1.5 : 1,
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.all(12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            // Header row: Index, Date, Type toggle (Keluar/Masuk), Delete
            Row(
              children: [
                CircleAvatar(
                  radius: 13,
                  backgroundColor: theme.colorScheme.primaryContainer,
                  child: Text(
                    '${widget.index}',
                    style: TextStyle(
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                      color: theme.colorScheme.onPrimaryContainer,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                Expanded(
                  child: InkWell(
                    borderRadius: BorderRadius.circular(8),
                    onTap: _pickDate,
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 6,
                        vertical: 5,
                      ),
                      child: Row(
                        mainAxisSize: MainAxisSize.min,
                        children: [
                          Icon(
                            Icons.calendar_today_outlined,
                            size: 13,
                            color: theme.colorScheme.onSurfaceVariant,
                          ),
                          const SizedBox(width: 4),
                          Flexible(
                            child: Text(
                              s.formatShortDate(item.date),
                              maxLines: 1,
                              overflow: TextOverflow.ellipsis,
                              style: theme.textTheme.bodySmall?.copyWith(
                                color: theme.colorScheme.onSurfaceVariant,
                                fontWeight: FontWeight.w500,
                              ),
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(width: 6),
                InkWell(
                  borderRadius: BorderRadius.circular(20),
                  onTap: _toggleType,
                  child: Container(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 10,
                      vertical: 5,
                    ),
                    decoration: BoxDecoration(
                      color: typeColor.withValues(alpha: 0.14),
                      borderRadius: BorderRadius.circular(20),
                    ),
                    child: Row(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          isIncome
                              ? Icons.arrow_downward_rounded
                              : Icons.arrow_upward_rounded,
                          size: 13,
                          color: typeColor,
                        ),
                        const SizedBox(width: 4),
                        Text(
                          isIncome ? s.incomeShort : s.expenseShort,
                          style: TextStyle(
                            color: typeColor,
                            fontSize: 12,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
                const SizedBox(width: 2),
                IconButton(
                  tooltip: s.deleteItemTooltip,
                  visualDensity: VisualDensity.compact,
                  onPressed: widget.onRemove,
                  icon: Icon(
                    Icons.delete_outline_rounded,
                    size: 20,
                    color: theme.colorScheme.error,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 10),

            // Body: Left = Receipt preview, Right = Stacked fields (Nama/Toko, Nominal, Kategori, Catatan)
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (item.hasReceipt) ...[
                  ReceiptThumbnailButton(
                    galleryAssetId: item.receiptGalleryId!,
                    width: 96,
                    height: 214,
                  ),
                  const SizedBox(width: 10),
                ],
                Expanded(
                  child: Column(
                    children: [
                      TextField(
                        controller: _titleController,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (val) {
                          item.title = val;
                          widget.onChanged();
                        },
                        decoration: InputDecoration(
                          labelText: s.itemNameLabel,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _amountController,
                        keyboardType: TextInputType.number,
                        inputFormatters: [
                          FilteringTextInputFormatter.digitsOnly,
                        ],
                        onChanged: _onAmountChanged,
                        style: const TextStyle(fontWeight: FontWeight.bold),
                        decoration: InputDecoration(
                          labelText: s.amountShortLabel,
                          prefixText: 'Rp ',
                          isDense: true,
                          border: const OutlineInputBorder(),
                          helperText: missingAmount ? s.fillAmountHelper : null,
                          helperStyle: const TextStyle(
                            color: Color(0xFFD97706),
                            fontWeight: FontWeight.w600,
                          ),
                        ),
                      ),
                      const SizedBox(height: 8),
                      DropdownButtonFormField<int?>(
                        key: ValueKey(
                          'cat_${item.localId}_${item.type.name}_$validCategoryId',
                        ),
                        initialValue: validCategoryId,
                        isExpanded: true,
                        decoration: InputDecoration(
                          labelText: s.categoryLabel,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                        items: widget.categories.map((cat) {
                          final color = Color(cat.colorValue);
                          return DropdownMenuItem<int?>(
                            value: cat.id,
                            child: Row(
                              children: [
                                Icon(
                                  CategoryIcons.fromKey(cat.iconKey),
                                  size: 18,
                                  color: color,
                                ),
                                const SizedBox(width: 8),
                                Expanded(
                                  child: Text(
                                    s.categoryDisplayName(cat.name),
                                    maxLines: 1,
                                    overflow: TextOverflow.ellipsis,
                                  ),
                                ),
                              ],
                            ),
                          );
                        }).toList(),
                        onChanged: (val) {
                          item.categoryId = val;
                          widget.onChanged();
                        },
                      ),
                      const SizedBox(height: 8),
                      TextField(
                        controller: _noteController,
                        textCapitalization: TextCapitalization.sentences,
                        onChanged: (val) {
                          item.note = val;
                          widget.onChanged();
                        },
                        decoration: InputDecoration(
                          labelText: s.noteOptionalLabel,
                          hintText: s.itemNoteHint,
                          isDense: true,
                          border: const OutlineInputBorder(),
                        ),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
