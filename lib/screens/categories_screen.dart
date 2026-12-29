import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../l10n/app_strings.dart';
import '../models/category_model.dart';
import '../models/transaction_type.dart';
import '../providers/money_provider.dart';
import '../utils/category_icons.dart';

class CategoriesScreen extends StatefulWidget {
  const CategoriesScreen({super.key});

  @override
  State<CategoriesScreen> createState() => _CategoriesScreenState();
}

class _CategoriesScreenState extends State<CategoriesScreen>
    with SingleTickerProviderStateMixin {
  late final TabController _tabController;

  @override
  void initState() {
    super.initState();
    _tabController = TabController(length: 2, vsync: this);
  }

  @override
  void dispose() {
    _tabController.dispose();
    super.dispose();
  }

  Future<void> _showCategoryEditor({
    required TransactionType type,
    CategoryModel? existing,
  }) async {
    final s = AppStrings.read(context);
    final nameController = TextEditingController(
      text: existing != null ? s.categoryDisplayName(existing.name) : '',
    );
    var selectedIcon = existing?.iconKey ?? 'category';
    var selectedColor = existing?.colorValue ?? CategoryIcons.palette.first;

    final saved = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      shape: const RoundedRectangleBorder(
        borderRadius: BorderRadius.vertical(top: Radius.circular(20)),
      ),
      builder: (ctx) {
        return StatefulBuilder(
          builder: (ctx, setModalState) {
            return Padding(
              padding: EdgeInsets.fromLTRB(
                20,
                16,
                20,
                MediaQuery.of(ctx).viewInsets.bottom + 20,
              ),
              child: SingleChildScrollView(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      existing == null
                          ? s.addCategoryBtn(type)
                          : s.editCategoryTitle,
                      style: Theme.of(ctx).textTheme.titleMedium?.copyWith(
                            fontWeight: FontWeight.bold,
                          ),
                    ),
                    const SizedBox(height: 14),
                    TextField(
                      controller: nameController,
                      autofocus: true,
                      textCapitalization: TextCapitalization.words,
                      decoration: InputDecoration(
                        labelText: s.categoryNameLabel,
                        hintText: s.categoryNameHint,
                        border: const OutlineInputBorder(),
                      ),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.pickColorLabel,
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 10,
                      runSpacing: 10,
                      children: CategoryIcons.palette.map((colorVal) {
                        final isSelected = selectedColor == colorVal;
                        return GestureDetector(
                          onTap: () =>
                              setModalState(() => selectedColor = colorVal),
                          child: Container(
                            width: 34,
                            height: 34,
                            decoration: BoxDecoration(
                              color: Color(colorVal),
                              shape: BoxShape.circle,
                              border: isSelected
                                  ? Border.all(
                                      color: Theme.of(ctx)
                                          .colorScheme
                                          .onSurface,
                                      width: 3,
                                    )
                                  : null,
                            ),
                            child: isSelected
                                ? const Icon(
                                    Icons.check_rounded,
                                    color: Colors.white,
                                    size: 18,
                                  )
                                : null,
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 16),
                    Text(
                      s.pickIconLabel,
                      style: Theme.of(ctx).textTheme.labelLarge,
                    ),
                    const SizedBox(height: 8),
                    Wrap(
                      spacing: 8,
                      runSpacing: 8,
                      children: CategoryIcons.map.entries.map((entry) {
                        final isSelected = selectedIcon == entry.key;
                        return InkWell(
                          borderRadius: BorderRadius.circular(12),
                          onTap: () =>
                              setModalState(() => selectedIcon = entry.key),
                          child: Container(
                            width: 44,
                            height: 44,
                            decoration: BoxDecoration(
                              color: isSelected
                                  ? Color(selectedColor).withValues(alpha: 0.2)
                                  : Theme.of(ctx)
                                      .colorScheme
                                      .surfaceContainerHighest,
                              borderRadius: BorderRadius.circular(12),
                              border: isSelected
                                  ? Border.all(
                                      color: Color(selectedColor),
                                      width: 2,
                                    )
                                  : null,
                            ),
                            child: Icon(
                              entry.value,
                              color: isSelected
                                  ? Color(selectedColor)
                                  : Theme.of(ctx).colorScheme.onSurfaceVariant,
                            ),
                          ),
                        );
                      }).toList(),
                    ),
                    const SizedBox(height: 20),
                    FilledButton(
                      style: FilledButton.styleFrom(
                        minimumSize: const Size.fromHeight(48),
                      ),
                      onPressed: () {
                        if (nameController.text.trim().isEmpty) return;
                        Navigator.of(ctx).pop(true);
                      },
                      child: Text(existing == null ? s.add : s.save),
                    ),
                  ],
                ),
              ),
            );
          },
        );
      },
    );

    if (saved == true && mounted) {
      final provider = context.read<MoneyProvider>();
      final name = nameController.text.trim();
      if (existing == null) {
        await provider.addCategory(
          CategoryModel(
            name: name,
            type: type,
            iconKey: selectedIcon,
            colorValue: selectedColor,
            isDefault: false,
            createdAt: DateTime.now(),
          ),
        );
      } else {
        await provider.updateCategory(
          existing.copyWith(
            name: name,
            iconKey: selectedIcon,
            colorValue: selectedColor,
          ),
        );
      }
    }
    nameController.dispose();
  }

  Future<void> _confirmDelete(CategoryModel category) async {
    final s = AppStrings.read(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (ctx) => AlertDialog(
        title: Text(s.deleteCategoryTitle),
        content: Text(s.deleteCategoryBody(s.categoryDisplayName(category.name))),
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

    if (confirmed == true && mounted && category.id != null) {
      await context.read<MoneyProvider>().deleteCategory(category.id!);
    }
  }

  @override
  Widget build(BuildContext context) {
    final provider = context.watch<MoneyProvider>();
    final s = provider.strings;
    final expenseCategories = provider.categoriesByType(TransactionType.expense);
    final incomeCategories = provider.categoriesByType(TransactionType.income);

    return Column(
      children: [
        TabBar(
          controller: _tabController,
          tabs: [
            Tab(text: s.expense),
            Tab(text: s.income),
          ],
        ),
        Expanded(
          child: TabBarView(
            controller: _tabController,
            children: [
              _buildList(expenseCategories, TransactionType.expense, s),
              _buildList(incomeCategories, TransactionType.income, s),
            ],
          ),
        ),
      ],
    );
  }

  Widget _buildList(
    List<CategoryModel> list,
    TransactionType type,
    AppStrings s,
  ) {
    final theme = Theme.of(context);
    return ListView(
      padding: const EdgeInsets.fromLTRB(16, 12, 16, 80),
      children: [
        FilledButton.tonalIcon(
          onPressed: () => _showCategoryEditor(type: type),
          icon: const Icon(Icons.add_rounded),
          label: Text(s.addCategoryBtn(type)),
        ),
        const SizedBox(height: 12),
        ...list.map((cat) {
          final color = Color(cat.colorValue);
          return Card(
            elevation: 0,
            color: theme.colorScheme.surfaceContainerLow,
            margin: const EdgeInsets.only(bottom: 8),
            child: ListTile(
              leading: CircleAvatar(
                backgroundColor: color.withValues(alpha: 0.16),
                child: Icon(
                  CategoryIcons.fromKey(cat.iconKey),
                  color: color,
                  size: 20,
                ),
              ),
              title: Text(
                s.categoryDisplayName(cat.name),
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(
                cat.isDefault ? s.defaultCategorySub : s.customCategorySub,
                style: theme.textTheme.bodySmall?.copyWith(
                  color: theme.colorScheme.onSurfaceVariant,
                ),
              ),
              trailing: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  IconButton(
                    tooltip: s.edit,
                    icon: const Icon(Icons.edit_outlined, size: 20),
                    onPressed: () =>
                        _showCategoryEditor(type: type, existing: cat),
                  ),
                  IconButton(
                    tooltip: s.delete,
                    icon: const Icon(Icons.delete_outline_rounded, size: 20),
                    onPressed: () => _confirmDelete(cat),
                  ),
                ],
              ),
            ),
          );
        }),
      ],
    );
  }
}
