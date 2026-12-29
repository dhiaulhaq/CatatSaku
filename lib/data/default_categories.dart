import '../models/category_model.dart';
import '../models/transaction_type.dart';

List<CategoryModel> buildDefaultCategories() {
  final now = DateTime.now();
  return [
    // Expense defaults
    CategoryModel(
      name: 'Makanan & Minuman',
      type: TransactionType.expense,
      iconKey: 'restaurant',
      colorValue: 0xFFFB8C00,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Belanja Harian',
      type: TransactionType.expense,
      iconKey: 'shopping_cart',
      colorValue: 0xFF1E88E5,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Transportasi',
      type: TransactionType.expense,
      iconKey: 'directions_car',
      colorValue: 0xFF00897B,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Tagihan & Utilitas',
      type: TransactionType.expense,
      iconKey: 'receipt_long',
      colorValue: 0xFFE53935,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Kesehatan',
      type: TransactionType.expense,
      iconKey: 'medical_services',
      colorValue: 0xFFD81B60,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Hiburan',
      type: TransactionType.expense,
      iconKey: 'movie',
      colorValue: 0xFF8E24AA,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Lainnya',
      type: TransactionType.expense,
      iconKey: 'category',
      colorValue: 0xFF546E7A,
      isDefault: true,
      createdAt: now,
    ),
    // Income defaults
    CategoryModel(
      name: 'Gaji',
      type: TransactionType.income,
      iconKey: 'payments',
      colorValue: 0xFF43A047,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Freelance & Bisnis',
      type: TransactionType.income,
      iconKey: 'work',
      colorValue: 0xFF039BE5,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Bonus & Hadiah',
      type: TransactionType.income,
      iconKey: 'card_giftcard',
      colorValue: 0xFF8E24AA,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Investasi',
      type: TransactionType.income,
      iconKey: 'trending_up',
      colorValue: 0xFF00897B,
      isDefault: true,
      createdAt: now,
    ),
    CategoryModel(
      name: 'Pemasukan Lainnya',
      type: TransactionType.income,
      iconKey: 'savings',
      colorValue: 0xFF3949AB,
      isDefault: true,
      createdAt: now,
    ),
  ];
}
