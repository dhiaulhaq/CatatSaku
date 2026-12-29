import 'transaction_type.dart';

class OcrTextLine {
  final String text;
  final double left;
  final double top;
  final double right;
  final double bottom;

  const OcrTextLine({
    required this.text,
    required this.left,
    required this.top,
    required this.right,
    required this.bottom,
  });

  double get centerY => (top + bottom) / 2.0;
  double get height => (bottom - top).abs();
}

class ParsedReceipt {
  final int? amount;
  final TransactionType suggestedType;
  final String? merchantName;
  final DateTime? date;
  final String? suggestedCategoryHint;
  final String rawText;
  final double confidenceScore;

  const ParsedReceipt({
    required this.amount,
    required this.suggestedType,
    required this.merchantName,
    required this.date,
    required this.suggestedCategoryHint,
    required this.rawText,
    required this.confidenceScore,
  });

  bool get hasAmount => amount != null && amount! > 0;
}
