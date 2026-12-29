import 'transaction_model.dart';
import 'transaction_type.dart';

class CalculatorItem {
  final String localId;
  String title;
  int amount;
  TransactionType type;
  int? categoryId;
  DateTime date;
  String note;
  String? receiptGalleryId;
  bool needsReview;

  CalculatorItem({
    required this.localId,
    required this.title,
    required this.amount,
    required this.type,
    this.categoryId,
    required this.date,
    this.note = '',
    this.receiptGalleryId,
    this.needsReview = false,
  });

  bool get hasReceipt =>
      receiptGalleryId != null && receiptGalleryId!.trim().isNotEmpty;

  bool get isValidForSave => amount > 0;

  TransactionModel toTransaction({required String fallbackTitle}) {
    final now = DateTime.now();
    final trimmedTitle = title.trim();
    final trimmedNote = note.trim();
    return TransactionModel(
      type: type,
      amount: amount,
      categoryId: categoryId,
      title: trimmedTitle.isNotEmpty ? trimmedTitle : fallbackTitle,
      note: trimmedNote.isEmpty ? null : trimmedNote,
      date: date,
      receiptGalleryId: receiptGalleryId,
      createdAt: now,
      updatedAt: now,
    );
  }
}
