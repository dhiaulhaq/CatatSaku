import 'transaction_type.dart';

class TransactionModel {
  final int? id;
  final TransactionType type;
  final int amount;
  final int? categoryId;
  final String title;
  final String? note;
  final DateTime date;

  /// Permanent gallery asset identifier (MediaStore ID on Android, PHAsset localIdentifier on iOS).
  /// The app does NOT store copies of receipt images internally.
  final String? receiptGalleryId;

  final DateTime createdAt;
  final DateTime updatedAt;

  const TransactionModel({
    this.id,
    required this.type,
    required this.amount,
    this.categoryId,
    required this.title,
    this.note,
    required this.date,
    this.receiptGalleryId,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get hasReceipt =>
      receiptGalleryId != null && receiptGalleryId!.trim().isNotEmpty;

  TransactionModel copyWith({
    int? id,
    TransactionType? type,
    int? amount,
    int? categoryId,
    bool clearCategory = false,
    String? title,
    String? note,
    bool clearNote = false,
    DateTime? date,
    String? receiptGalleryId,
    bool clearReceipt = false,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return TransactionModel(
      id: id ?? this.id,
      type: type ?? this.type,
      amount: amount ?? this.amount,
      categoryId: clearCategory ? null : (categoryId ?? this.categoryId),
      title: title ?? this.title,
      note: clearNote ? null : (note ?? this.note),
      date: date ?? this.date,
      receiptGalleryId: clearReceipt
          ? null
          : (receiptGalleryId ?? this.receiptGalleryId),
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }

  Map<String, Object?> toMap() {
    return {
      if (id != null) 'id': id,
      'type': type.dbValue,
      'amount': amount,
      'category_id': categoryId,
      'title': title,
      'note': note,
      'date': date.millisecondsSinceEpoch,
      'receipt_gallery_id': receiptGalleryId,
      'created_at': createdAt.millisecondsSinceEpoch,
      'updated_at': updatedAt.millisecondsSinceEpoch,
    };
  }

  factory TransactionModel.fromMap(Map<String, Object?> map) {
    final nowMs = DateTime.now().millisecondsSinceEpoch;
    return TransactionModel(
      id: map['id'] as int?,
      type: TransactionType.fromDb(map['type'] as String),
      amount: map['amount'] as int,
      categoryId: map['category_id'] as int?,
      title: map['title'] as String? ?? '',
      note: map['note'] as String?,
      date: DateTime.fromMillisecondsSinceEpoch(map['date'] as int? ?? nowMs),
      receiptGalleryId: map['receipt_gallery_id'] as String?,
      createdAt:
          DateTime.fromMillisecondsSinceEpoch(map['created_at'] as int? ?? nowMs),
      updatedAt:
          DateTime.fromMillisecondsSinceEpoch(map['updated_at'] as int? ?? nowMs),
    );
  }

  Map<String, dynamic> toJson({String? categoryName}) {
    return {
      'id': id,
      'type': type.dbValue,
      'amount': amount,
      'category_id': categoryId,
      'category_name': ?categoryName,
      'title': title,
      'note': note,
      'date': date.toIso8601String(),
      'receipt_gallery_id': receiptGalleryId,
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  factory TransactionModel.fromJson(Map<String, dynamic> json) {
    final now = DateTime.now();
    return TransactionModel(
      id: (json['id'] as num?)?.toInt(),
      type: TransactionType.fromDb(json['type'] as String? ?? 'expense'),
      amount: (json['amount'] as num?)?.toInt() ?? 0,
      categoryId: (json['category_id'] as num?)?.toInt(),
      title: json['title'] as String? ?? '',
      note: json['note'] as String?,
      date: DateTime.tryParse(json['date'] as String? ?? '') ?? now,
      receiptGalleryId: json['receipt_gallery_id'] as String?,
      createdAt: DateTime.tryParse(json['created_at'] as String? ?? '') ?? now,
      updatedAt: DateTime.tryParse(json['updated_at'] as String? ?? '') ?? now,
    );
  }
}
