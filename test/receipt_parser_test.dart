import 'package:flutter_test/flutter_test.dart';
import 'package:money_tracker/models/parsed_receipt.dart';
import 'package:money_tracker/models/transaction_type.dart';
import 'package:money_tracker/services/receipt_parser.dart';

void main() {
  group('ReceiptParser (Offline Rule-Based OCR)', () {
    test('parses Indomaret thermal receipt with split left/right bounding boxes', () {
      final ocrLines = [
        const OcrTextLine(text: 'INDOMARET', left: 80, top: 10, right: 220, bottom: 30),
        const OcrTextLine(text: 'JL. SUDIRMAN NO. 45 JAKARTA', left: 20, top: 36, right: 280, bottom: 52),
        const OcrTextLine(text: 'TELP: 021-5551234', left: 20, top: 58, right: 180, bottom: 74),
        const OcrTextLine(text: '28/11/2026 14:22', left: 20, top: 82, right: 180, bottom: 98),
        const OcrTextLine(text: 'AQUA 600ML 2 x 4.000', left: 20, top: 112, right: 190, bottom: 128),
        const OcrTextLine(text: '8.000', left: 230, top: 112, right: 280, bottom: 128),
        const OcrTextLine(text: 'ROTI TAWAR', left: 20, top: 136, right: 160, bottom: 152),
        const OcrTextLine(text: '18.500', left: 225, top: 136, right: 280, bottom: 152),
        const OcrTextLine(text: 'HARGA JUAL', left: 20, top: 164, right: 140, bottom: 180),
        const OcrTextLine(text: '26.500', left: 225, top: 164, right: 280, bottom: 180),
        const OcrTextLine(text: 'TOTAL', left: 20, top: 188, right: 100, bottom: 206),
        const OcrTextLine(text: '26.500', left: 225, top: 189, right: 280, bottom: 207),
        const OcrTextLine(text: 'TUNAI', left: 20, top: 214, right: 100, bottom: 230),
        const OcrTextLine(text: '50.000', left: 225, top: 214, right: 280, bottom: 230),
        const OcrTextLine(text: 'KEMBALI', left: 20, top: 238, right: 100, bottom: 254),
        const OcrTextLine(text: '23.500', left: 225, top: 238, right: 280, bottom: 254),
      ];

      final parsed = ReceiptParser.parse(ocrLines);

      expect(parsed.amount, 26500);
      expect(parsed.suggestedType, TransactionType.expense);
      expect(parsed.merchantName, 'Indomaret');
      expect(parsed.date, DateTime(2026, 11, 28));
      expect(parsed.suggestedCategoryHint, 'Belanja Harian');
    });

    test('parses restaurant receipt preferring GRAND TOTAL over SUBTOTAL and PB1', () {
      const receiptText = '''
KOPI KENANGAN GRAND INDONESIA
Tanggal: 15 Okt 2026
2x Kopi Kenangan Mantan   44.000
1x Roti Coklat            16.000
SUBTOTAL                  60.000
PB1 10%                    6.000
GRAND TOTAL           Rp 66.000,00
QRIS BCA                  66.000
''';

      final parsed = ReceiptParser.parsePlainText(receiptText);

      expect(parsed.amount, 66000);
      expect(parsed.suggestedType, TransactionType.expense);
      expect(parsed.date, DateTime(2026, 10, 15));
      expect(parsed.suggestedCategoryHint, 'Makanan & Minuman');
    });

    test('detects incoming bank transfer screenshot as income with two-line amount', () {
      const screenshotText = '''
BUKTI TRANSFER
TRANSFER MASUK
DANA DITERIMA DARI PT MAJU JAYA
Tanggal 25 Nov 2026
Gaji Bulanan November
Nominal Transfer
+Rp 7.500.000
No. Ref 2026112500012345
''';

      final parsed = ReceiptParser.parsePlainText(screenshotText);

      expect(parsed.amount, 7500000);
      expect(parsed.suggestedType, TransactionType.income);
      expect(parsed.date, DateTime(2026, 11, 25));
      expect(parsed.suggestedCategoryHint, 'Gaji');
    });

    test('parses outgoing QRIS / m-banking transfer and ignores admin fee', () {
      const qrisText = '''
PEMBAYARAN BERHASIL
SPBU PERTAMINA 34-12345
2026-11-20 08:15:00
Total Pembayaran
Rp 125,000.00
Biaya Admin Rp 2.500
Saldo Akhir Rp 4.800.000
''';

      final parsed = ReceiptParser.parsePlainText(qrisText);

      expect(parsed.amount, 125000);
      expect(parsed.suggestedType, TransactionType.expense);
      expect(parsed.date, DateTime(2026, 11, 20));
      expect(parsed.suggestedCategoryHint, 'Transportasi');
    });

    test('returns null amount cleanly for empty OCR text', () {
      final parsed = ReceiptParser.parse(const []);

      expect(parsed.amount, isNull);
      expect(parsed.hasAmount, isFalse);
      expect(parsed.suggestedType, TransactionType.expense);
    });
  });
}
