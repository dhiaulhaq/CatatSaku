import 'dart:math' as math;

import '../models/parsed_receipt.dart';
import '../models/transaction_type.dart';

class _AmountCandidate {
  final int value;
  final int score;
  final String sourceLine;

  const _AmountCandidate({
    required this.value,
    required this.score,
    required this.sourceLine,
  });
}

class _ExtractedNumber {
  final int value;
  final bool hasCurrencyPrefix;

  const _ExtractedNumber({
    required this.value,
    required this.hasCurrencyPrefix,
  });
}

/// Pure-Dart, 100% offline rule-based parser for Indonesian & international receipts
/// and mobile-banking transfer screenshots. No AI API required.
class ReceiptParser {
  static const int _minValidAmount = 100;
  static const int _maxValidAmount = 500000000;

  static ParsedReceipt parse(List<OcrTextLine> lines) {
    if (lines.isEmpty) {
      return const ParsedReceipt(
        amount: null,
        suggestedType: TransactionType.expense,
        merchantName: null,
        date: null,
        suggestedCategoryHint: null,
        rawText: '',
        confidenceScore: 0,
      );
    }

    final visualRows = _mergeHorizontalLines(lines);
    final rawText = visualRows.join('\n');

    final type = _detectType(rawText);
    final amountResult = _extractBestAmount(visualRows);
    final date = _extractDate(visualRows);
    final merchant = _extractMerchant(visualRows);
    final categoryHint = _suggestCategoryHint(rawText, type);

    return ParsedReceipt(
      amount: amountResult?.value,
      suggestedType: type,
      merchantName: merchant,
      date: date,
      suggestedCategoryHint: categoryHint,
      rawText: rawText,
      confidenceScore: amountResult == null
          ? 0.0
          : (amountResult.score.clamp(0, 140) / 140.0),
    );
  }

  /// Convenience helper for plain newline-separated OCR text (e.g., tests or fallback).
  static ParsedReceipt parsePlainText(String text) {
    final rawLines = text
        .split(RegExp(r'\r?\n'))
        .map((e) => e.trim())
        .where((e) => e.isNotEmpty)
        .toList();

    final ocrLines = <OcrTextLine>[];
    for (var i = 0; i < rawLines.length; i++) {
      final top = i * 24.0;
      ocrLines.add(
        OcrTextLine(
          text: rawLines[i],
          left: 0,
          top: top,
          right: 300,
          bottom: top + 20,
        ),
      );
    }
    return parse(ocrLines);
  }

  /// Groups OCR text lines that sit on the same horizontal visual row using bounding-box Y centers.
  static List<String> _mergeHorizontalLines(List<OcrTextLine> lines) {
    final sorted = [...lines]..sort((a, b) => a.centerY.compareTo(b.centerY));
    final rows = <List<OcrTextLine>>[];

    for (final line in sorted) {
      if (line.text.trim().isEmpty) continue;
      if (rows.isEmpty) {
        rows.add([line]);
        continue;
      }

      final currentRow = rows.last;
      final rowAvgY = currentRow.fold<double>(0, (s, l) => s + l.centerY) /
          currentRow.length;
      final rowAvgH = currentRow.fold<double>(0, (s, l) => s + l.height) /
          currentRow.length;
      final threshold = math.max(10.0, math.max(rowAvgH, line.height) * 0.65);

      if ((line.centerY - rowAvgY).abs() <= threshold) {
        currentRow.add(line);
      } else {
        rows.add([line]);
      }
    }

    return rows.map((row) {
      row.sort((a, b) => a.left.compareTo(b.left));
      return row.map((e) => e.text.trim()).join(' ').trim();
    }).where((r) => r.isNotEmpty).toList();
  }

  static TransactionType _detectType(String rawText) {
    final upper = rawText.toUpperCase();

    var incomeScore = 0;
    var expenseScore = 0;

    const strongIncomeKeywords = [
      'TRANSFER MASUK',
      'DANA MASUK',
      'UANG MASUK',
      'BERHASIL DITERIMA',
      'DANA DITERIMA',
      'PEMBAYARAN DITERIMA',
      'SALDO DITERIMA',
      'SLIP GAJI',
      'TAKE HOME PAY',
      'GAJI BERSIH',
      'PAYROLL',
      'MUTASI KREDIT',
      'CREDIT ADVICE',
      'PENGEMBALIAN DANA',
      'REFUND BERHASIL',
      'CASHBACK DITERIMA',
      'TOP UP BERHASIL DITERIMA',
    ];

    for (final kw in strongIncomeKeywords) {
      if (upper.contains(kw)) incomeScore += 3;
    }

    if (RegExp(r'\+\s*(RP\.?|IDR)\s*\d').hasMatch(upper)) {
      incomeScore += 3;
    }

    const expenseKeywords = [
      'STRUK',
      'KASIR',
      'KEMBALI',
      'KEMBALIAN',
      'CHANGE',
      'TOTAL BELANJA',
      'HARGA JUAL',
      'PPN',
      'SUBTOTAL',
      'SUB TOTAL',
      'QRIS',
      'PEMBAYARAN BERHASIL',
      'TRANSAKSI PEMBAYARAN',
      'TRANSFER KELUAR',
      'BIAYA ADMIN',
      'DEBIT',
      'TUNAI',
      'CASH',
    ];

    for (final kw in expenseKeywords) {
      if (upper.contains(kw)) expenseScore += 1;
    }

    if (incomeScore >= 3 && incomeScore > expenseScore) {
      return TransactionType.income;
    }
    return TransactionType.expense;
  }

  static _AmountCandidate? _extractBestAmount(List<String> rows) {
    final candidates = <_AmountCandidate>[];

    for (var i = 0; i < rows.length; i++) {
      final row = rows[i];
      final upper = row.toUpperCase();

      // Skip obvious non-monetary metadata lines.
      if (_isMetadataLine(upper)) continue;

      final numbers = _extractNumbersFromRow(row);
      if (numbers.isEmpty) continue;

      var rowScore = _scoreKeywordContext(upper);

      // Handle two-line layouts like:
      //   "TOTAL BAYAR"
      //   "Rp 150.000"
      if (i > 0) {
        final prevUpper = rows[i - 1].toUpperCase();
        final prevNumbers = _extractNumbersFromRow(rows[i - 1]);
        if (prevNumbers.isEmpty) {
          final prevKwScore = _scoreKeywordContext(prevUpper);
          if (prevKwScore > 0) {
            rowScore = math.max(rowScore, prevKwScore - 5);
          } else if (prevKwScore < -50) {
            rowScore += prevKwScore;
          }
        }
      }

      // Position bonus: totals usually sit in the lower half of receipts.
      if (rows.length >= 4 && i >= (rows.length * 0.45).floor()) {
        rowScore += 8;
      }

      // On a line with multiple numbers (e.g. "2 x 15.000  30.000" or "TOTAL 3 45.000"),
      // the rightmost number is almost always the line total.
      final chosen = numbers.last;
      var finalScore = rowScore;
      if (chosen.hasCurrencyPrefix) {
        finalScore += 18;
      }
      if (chosen.value >= 1000) {
        finalScore += 5;
      }

      candidates.add(
        _AmountCandidate(
          value: chosen.value,
          score: finalScore,
          sourceLine: row,
        ),
      );
    }

    if (candidates.isEmpty) return null;

    // Sort primarily by score descending, then by amount descending as tie-breaker.
    candidates.sort((a, b) {
      final byScore = b.score.compareTo(a.score);
      if (byScore != 0) return byScore;
      return b.value.compareTo(a.value);
    });

    // If best candidate has severely negative score (e.g., only change/discount lines found),
    // still avoid returning obvious garbage if a neutral candidate exists.
    final best = candidates.first;
    if (best.score < -30) {
      return null;
    }
    return best;
  }

  static bool _isMetadataLine(String upper) {
    const blockedPrefixes = [
      'NPWP',
      'TELP',
      'TLP',
      'TEL:',
      'PHONE',
      'WHATSAPP',
      'NO. STRUK',
      'NO STRUK',
      'NO. REF',
      'NO REF',
      'REF NO',
      'NO. TRX',
      'TRX ID',
      'ORDER ID',
      'INVOICE NO',
      'NO. REK',
      'REKENING',
      'TRACE',
      'APPROVAL',
      'APPR CODE',
      'BATCH',
      'TID:',
      'MID:',
      'MERCHANT ID',
      'TERMINAL ID',
      'CARD NO',
      'NO. KARTU',
    ];
    for (final prefix in blockedPrefixes) {
      if (upper.contains(prefix)) return true;
    }
    return false;
  }

  static int _scoreKeywordContext(String upper) {
    // Strong negative / non-total lines first.
    const strongNegative = [
      'KEMBALIAN',
      'KEMBALI',
      'CHANGE',
      'DISKON',
      'DISCOUNT',
      'POTONGAN',
      'HEMAT',
      'VOUCHER',
      'POIN',
      'POINT',
      'BIAYA ADMIN',
      'ADMIN FEE',
      'PAJAK',
      'PPN',
      'TAX',
      'SERVICE CHARGE',
      'PB1',
      'SALDO AKHIR',
      'SISA SALDO',
    ];
    for (final kw in strongNegative) {
      if (upper.contains(kw)) return -100;
    }

    // Highest priority exact total labels.
    const highestPriority = [
      'GRAND TOTAL',
      'TOTAL BAYAR',
      'TOTAL PEMBAYARAN',
      'TOTAL TAGIHAN',
      'TOTAL BELANJA',
      'TOTAL TRANSAKSI',
      'TOTAL HARGA',
      'JUMLAH BAYAR',
      'NOMINAL TRANSFER',
      'TOTAL TRANSFER',
      'AMOUNT DUE',
      'TOTAL AMOUNT',
      'NET TOTAL',
      'TAKE HOME PAY',
      'GAJI BERSIH',
      'DANA DITERIMA',
      'TRANSFER MASUK',
    ];
    for (final kw in highestPriority) {
      if (upper.contains(kw)) return 110;
    }

    // Standard total labels (ensure SUBTOTAL is ranked lower than TOTAL).
    if (upper.contains('SUBTOTAL') ||
        upper.contains('SUB TOTAL') ||
        upper.contains('SUB-TOTAL')) {
      return 55;
    }

    const strongTotal = [
      'TOTAL',
      'JUMLAH',
      'NOMINAL',
      'TAGIHAN',
      'HARGA JUAL',
      'AMOUNT',
      'BAYAR',
    ];
    for (final kw in strongTotal) {
      if (RegExp('\\b$kw\\b').hasMatch(upper) || upper.contains(kw)) {
        // Cash tendered lines like "TUNAI / BAYAR" shouldn't beat "TOTAL".
        if (upper.contains('TUNAI') || upper.contains('CASH')) {
          return 35;
        }
        return 85;
      }
    }

    // Cash tendered / payment method lines (moderate fallback if no TOTAL line exists).
    if (upper.contains('TUNAI') || upper.contains('CASH')) {
      return 25;
    }
    if (upper.contains('QRIS') ||
        upper.contains('DEBIT') ||
        upper.contains('GOPAY') ||
        upper.contains('OVO') ||
        upper.contains('DANA') ||
        upper.contains('SHOPEEPAY')) {
      return 45;
    }

    return 10;
  }

  static List<_ExtractedNumber> _extractNumbersFromRow(String row) {
    // Strip dates, times, and phone numbers before matching currency numbers.
    var cleaned = row
        .replaceAll(RegExp(r'\b\d{1,2}[/\-\.]\d{1,2}[/\-\.]\d{2,4}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{4}[/\-\.]\d{1,2}[/\-\.]\d{1,2}\b'), ' ')
        .replaceAll(RegExp(r'\b\d{1,2}:\d{2}(?::\d{2})?\b'), ' ')
        .replaceAll(RegExp(r'\b(?:\+62|62|0)\d{2,3}[\-\s]?\d{3,4}[\-\s]?\d{3,5}\b'), ' ')
        // Strip item quantities like "2x" or "2 x"
        .replaceAll(RegExp(r'\b\d{1,3}\s*[xX\*]\s*'), ' ');

    final regex = RegExp(
      r'(?:(Rp\.?|IDR)\s*)?(\d{1,3}(?:[.,]\d{3})+(?:[.,]\d{1,2})?|\d{3,9}(?:[.,]\d{1,2})?)',
      caseSensitive: false,
    );

    final results = <_ExtractedNumber>[];
    for (final match in regex.allMatches(cleaned)) {
      final hasPrefix = match.group(1) != null;
      final token = match.group(2);
      if (token == null) continue;

      final parsed = _parseCurrencyToken(token);
      if (parsed == null) continue;
      if (parsed < _minValidAmount || parsed > _maxValidAmount) continue;

      // Avoid treating years like 2024..2030 as amounts unless currency prefix is present.
      if (!hasPrefix &&
          !token.contains('.') &&
          !token.contains(',') &&
          parsed >= 2000 &&
          parsed <= 2035) {
        continue;
      }

      results.add(
        _ExtractedNumber(value: parsed, hasCurrencyPrefix: hasPrefix),
      );
    }

    return results;
  }

  static int? _parseCurrencyToken(String raw) {
    var token = raw.trim();
    if (token.isEmpty) return null;

    // Leading zero without separator (e.g. "001234") is usually an ID/code, not money.
    if (token.startsWith('0') && token.length > 1) return null;

    // Case 1: Both '.' and ',' appear -> whichever comes last with 1-2 digits is decimal.
    if (token.contains('.') && token.contains(',')) {
      final lastDot = token.lastIndexOf('.');
      final lastComma = token.lastIndexOf(',');
      if (lastComma > lastDot) {
        // Indonesian style: 125.000,00
        final parts = token.split(',');
        final intPart = parts.first.replaceAll('.', '');
        return int.tryParse(intPart);
      } else {
        // US style: 125,000.00
        final parts = token.split('.');
        final intPart = parts.first.replaceAll(',', '');
        return int.tryParse(intPart);
      }
    }

    // Case 2: Only dots (e.g. "45.500", "1.250.000", or "45000.00").
    if (token.contains('.')) {
      final parts = token.split('.');
      if (parts.length == 2 && parts.last.length <= 2) {
        // Decimal like "45000.00"
        return int.tryParse(parts.first);
      }
      // Validate thousand groups (every group after first must have 3 digits).
      final validThousands =
          parts.skip(1).every((segment) => segment.length == 3);
      if (!validThousands) return null;
      return int.tryParse(parts.join());
    }

    // Case 3: Only commas (e.g. "45,500", "1,250,000", or "45000,00").
    if (token.contains(',')) {
      final parts = token.split(',');
      if (parts.length == 2 && parts.last.length <= 2) {
        // Decimal like "45000,00"
        return int.tryParse(parts.first);
      }
      final validThousands =
          parts.skip(1).every((segment) => segment.length == 3);
      if (!validThousands) return null;
      return int.tryParse(parts.join());
    }

    // Case 4: Plain integer digits.
    return int.tryParse(token);
  }

  static DateTime? _extractDate(List<String> rows) {
    final nowYear = DateTime.now().year;
    final fullText = rows.join('\n');

    // Pattern 1: yyyy-MM-dd or yyyy/MM/dd
    final isoMatch =
        RegExp(r'\b(20\d{2})[/\-](\d{1,2})[/\-](\d{1,2})\b').firstMatch(fullText);
    if (isoMatch != null) {
      final date = _buildSafeDate(
        int.parse(isoMatch.group(1)!),
        int.parse(isoMatch.group(2)!),
        int.parse(isoMatch.group(3)!),
        nowYear,
      );
      if (date != null) return date;
    }

    // Pattern 2: dd/MM/yyyy or dd-MM-yyyy or dd.MM.yyyy or dd/MM/yy
    final dmyMatch = RegExp(
      r'\b(\d{1,2})[/\-\.](\d{1,2})[/\-\.](\d{2,4})\b',
    ).firstMatch(fullText);
    if (dmyMatch != null) {
      var year = int.parse(dmyMatch.group(3)!);
      if (year < 100) year += 2000;
      final date = _buildSafeDate(
        year,
        int.parse(dmyMatch.group(2)!),
        int.parse(dmyMatch.group(1)!),
        nowYear,
      );
      if (date != null) return date;
    }

    // Pattern 3: dd MMM yyyy (Indonesian & English month names)
    const monthLookup = {
      'JAN': 1,
      'JANUARI': 1,
      'JANUARY': 1,
      'FEB': 2,
      'FEBRUARI': 2,
      'FEBRUARY': 2,
      'MAR': 3,
      'MARET': 3,
      'MARCH': 3,
      'APR': 4,
      'APRIL': 4,
      'MEI': 5,
      'MAY': 5,
      'JUN': 6,
      'JUNI': 6,
      'JUNE': 6,
      'JUL': 7,
      'JULI': 7,
      'JULY': 7,
      'AGU': 8,
      'AGUSTUS': 8,
      'AUG': 8,
      'AUGUST': 8,
      'SEP': 9,
      'SEPT': 9,
      'SEPTEMBER': 9,
      'OKT': 10,
      'OKTOBER': 10,
      'OCT': 10,
      'OCTOBER': 10,
      'NOV': 11,
      'NOVEMBER': 11,
      'DES': 12,
      'DESEMBER': 12,
      'DEC': 12,
      'DECEMBER': 12,
    };

    final namedMatch = RegExp(
      r'\b(\d{1,2})\s+([A-Za-z]{3,10})\s+(20\d{2})\b',
    ).firstMatch(fullText);
    if (namedMatch != null) {
      final month = monthLookup[namedMatch.group(2)!.toUpperCase()];
      if (month != null) {
        final date = _buildSafeDate(
          int.parse(namedMatch.group(3)!),
          month,
          int.parse(namedMatch.group(1)!),
          nowYear,
        );
        if (date != null) return date;
      }
    }

    return null;
  }

  static DateTime? _buildSafeDate(int year, int month, int day, int nowYear) {
    if (year < 2015 || year > nowYear + 1) return null;
    if (month < 1 || month > 12) return null;
    if (day < 1 || day > 31) return null;
    final dt = DateTime(year, month, day);
    if (dt.year != year || dt.month != month || dt.day != day) return null;
    return dt;
  }

  static String? _extractMerchant(List<String> rows) {
    const genericHeaders = [
      'STRUK',
      'RECEIPT',
      'NOTA',
      'BUKTI TRANSAKSI',
      'BUKTI TRANSFER',
      'TRANSAKSI BERHASIL',
      'PEMBAYARAN BERHASIL',
      'TRANSFER BERHASIL',
      'SELAMAT DATANG',
      'TERIMA KASIH',
      'COPY',
    ];

    const addressPrefixes = [
      'JL.',
      'JL ',
      'JALAN ',
      'NO.',
      'RT ',
      'RW ',
      'KEC.',
      'KEL.',
      'KOTA ',
      'KAB.',
      'NPWP',
      'TELP',
      'IG:',
      'WA:',
    ];

    final limit = math.min(rows.length, 6);
    for (var i = 0; i < limit; i++) {
      final candidate = rows[i].trim();
      if (candidate.length < 3 || candidate.length > 48) continue;

      final upper = candidate.toUpperCase();
      if (genericHeaders.any((g) => upper == g || upper.startsWith(g))) {
        continue;
      }
      if (addressPrefixes.any((a) => upper.startsWith(a))) {
        continue;
      }

      // Skip lines dominated by digits or symbols.
      final letters = RegExp(r'[A-Za-z]').allMatches(candidate).length;
      if (letters < 3 || letters < candidate.length * 0.4) continue;

      // Skip lines that look like a date/time or currency total.
      if (upper.contains('TOTAL') || upper.contains('RP ')) continue;

      return _toReadableTitle(candidate);
    }
    return null;
  }

  static String _toReadableTitle(String raw) {
    final cleaned = raw.replaceAll(RegExp(r'\s+'), ' ').trim();
    if (cleaned == cleaned.toUpperCase() && cleaned.length > 4) {
      return cleaned
          .split(' ')
          .map(
            (w) => w.length <= 2
                ? w
                : '${w[0].toUpperCase()}${w.substring(1).toLowerCase()}',
          )
          .join(' ');
    }
    return cleaned;
  }

  static String? _suggestCategoryHint(String rawText, TransactionType type) {
    final upper = rawText.toUpperCase();

    if (type == TransactionType.income) {
      if (upper.contains('GAJI') ||
          upper.contains('PAYROLL') ||
          upper.contains('SALARY')) {
        return 'Gaji';
      }
      if (upper.contains('BONUS') || upper.contains('HADIAH')) {
        return 'Bonus & Hadiah';
      }
      if (upper.contains('DIVIDEN') ||
          upper.contains('SAHAM') ||
          upper.contains('REKSADANA')) {
        return 'Investasi';
      }
      return 'Freelance & Bisnis';
    }

    const expenseCategoryKeywords = <String, List<String>>{
      'Makanan & Minuman': [
        'KOPI',
        'COFFEE',
        'CAFE',
        'RESTO',
        'WARUNG',
        'BAKMI',
        'MIE',
        'NASI',
        'AYAM',
        'SOTO',
        'BAKERY',
        'STARBUCKS',
        'KENANGAN',
        'JANJI JIWA',
        'MCD',
        'KFC',
        'HOKBEN',
        'SOLARIA',
        'MIXUE',
        'CHATIME',
        'GOFOOD',
        'GRABFOOD',
        'ES TEH',
        'LATTE',
      ],
      'Belanja Harian': [
        'INDOMARET',
        'ALFAMART',
        'ALFAMIDI',
        'SUPERINDO',
        'HYPERMART',
        'TRANSMART',
        'LOTTEMART',
        'FAMILYMART',
        'LAWSON',
        'CIRCLE K',
        'MINIMARKET',
        'SUPERMARKET',
        'TOKOPEDIA',
        'SHOPEE',
      ],
      'Transportasi': [
        'PERTAMINA',
        'SHELL',
        'SPBU',
        'PERTALITE',
        'PERTAMAX',
        'PARKIR',
        'PARKING',
        'TOL ',
        'E-TOLL',
        'GOJEK',
        'GORIDE',
        'GOCAR',
        'GRAB',
        'BLUEBIRD',
        'KAI',
        'MRT',
        'TRANSJAKARTA',
        'BENSIN',
      ],
      'Tagihan & Utilitas': [
        'PLN',
        'LISTRIK',
        'TOKEN',
        'PDAM',
        'INDIHOME',
        'BIZNET',
        'FIRST MEDIA',
        'TELKOMSEL',
        'INDOSAT',
        'XL AXIATA',
        'PULSA',
        'PAKET DATA',
        'BPJS',
        'INTERNET',
        'WIFI',
      ],
      'Kesehatan': [
        'APOTEK',
        'KIMIA FARMA',
        'K24',
        'GUARDIAN',
        'WATSONS',
        'KLINIK',
        'RUMAH SAKIT',
        'HOSPITAL',
        'DOKTER',
        'LAB',
        'HALODOC',
        'OBAT',
      ],
      'Hiburan': [
        'XXI',
        'CGV',
        'CINEPOLIS',
        'BIOSKOP',
        'NETFLIX',
        'SPOTIFY',
        'YOUTUBE',
        'STEAM',
        'PLAYSTATION',
        'KARAOKE',
        'TIKET',
      ],
    };

    for (final entry in expenseCategoryKeywords.entries) {
      if (entry.value.any(upper.contains)) {
        return entry.key;
      }
    }
    return null;
  }
}
