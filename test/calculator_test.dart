import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money_tracker/app.dart';
import 'package:money_tracker/data/app_database.dart';
import 'package:money_tracker/l10n/app_strings.dart';
import 'package:money_tracker/models/calculator_item.dart';
import 'package:money_tracker/models/transaction_type.dart';
import 'package:money_tracker/providers/money_provider.dart';
import 'package:money_tracker/utils/calculator_share_formatter.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  group('CalculatorShareFormatter', () {
    test('formats expense breakdown text cleanly in Indonesian', () {
      final items = [
        CalculatorItem(
          localId: '1',
          title: 'Indomaret',
          amount: 26500,
          type: TransactionType.expense,
          categoryId: 2,
          date: DateTime(2026, 12, 26),
          note: 'Air mineral & snack',
        ),
        CalculatorItem(
          localId: '2',
          title: 'Kopi Kenangan',
          amount: 66000,
          type: TransactionType.expense,
          categoryId: 1,
          date: DateTime(2026, 12, 27),
        ),
      ];

      final text = CalculatorShareFormatter.format(
        items: items,
        categoryNames: const {
          1: 'Makanan & Minuman',
          2: 'Belanja Harian',
        },
        sessionTitle: 'Perjalanan Dinas',
      );

      expect(text, contains('*Rincian Pengeluaran — CatatSaku*'));
      expect(text, contains('Judul: Perjalanan Dinas'));
      expect(text, contains('Periode: 26 Des 2026 – 27 Des 2026'));
      expect(text, contains('1. Indomaret (26 Des 2026)'));
      expect(text, contains('Kategori: Belanja Harian'));
      expect(text, contains('Catatan: Air mineral & snack'));
      expect(text, contains('2. Kopi Kenangan (27 Des 2026)'));
      expect(text, contains('Total Item: 2'));
      expect(text, contains('Total Pengeluaran: Rp 92.500'));
    });

    test('formats mixed income and expense items cleanly in English', () {
      final items = [
        CalculatorItem(
          localId: '1',
          title: 'Office Reimburse',
          amount: 200000,
          type: TransactionType.income,
          categoryId: 10,
          date: DateTime(2026, 12, 28),
        ),
        CalculatorItem(
          localId: '2',
          title: 'Gas Station',
          amount: 125000,
          type: TransactionType.expense,
          categoryId: 3,
          date: DateTime(2026, 12, 28),
        ),
      ];

      final text = CalculatorShareFormatter.format(
        items: items,
        categoryNames: const {
          3: 'Transportasi',
          10: 'Bonus & Hadiah',
        },
        strings: const AppStrings(AppLanguage.en),
      );

      expect(text, contains('*Financial Summary — CatatSaku*'));
      expect(text, contains('Date: 28 Dec 2026'));
      expect(text, contains('Category: Transportation'));
      expect(text, contains('Total Income: Rp 200.000'));
      expect(text, contains('Total Expenses: Rp 125.000'));
      expect(text, contains('Net Balance: Rp 75.000'));
    });
  });

  group('CalculatorScreen batch editing, cancel, unify category, and save', () {
    testWidgets(
        'opens via Home AppBar icon, supports Cancel back to empty state, unifies category, and saves to DB',
        (WidgetTester tester) async {
      tester.view.physicalSize = const Size(1080, 2200);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.resetPhysicalSize);
      addTearDown(tester.view.resetDevicePixelRatio);

      final db = AppDatabase.forTest(inMemoryDatabasePath);
      final provider = MoneyProvider(database: db);

      await tester.runAsync(() => provider.init());

      await tester.pumpWidget(
        MoneyTrackerApp(
          providerOverride: provider,
          autoInit: false,
        ),
      );
      await tester.pumpAndSettle();

      // Open Calculator via Home AppBar icon
      await tester.tap(find.byIcon(Icons.calculate_outlined));
      await tester.pumpAndSettle();
      expect(find.text('Kalkulator Struk Massal'), findsOneWidget);
      expect(find.text('Manual'), findsOneWidget);

      // Tap Manual then Cancel -> returns cleanly to empty initial state
      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();
      expect(find.text('Batal'), findsAtLeastNWidgets(1));

      await tester.tap(find.text('Batal').first);
      await tester.pumpAndSettle();
      expect(find.text('Kalkulator Struk Massal'), findsOneWidget);

      // Now add two manual items
      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();
      await tester.tap(find.text('Manual'));
      await tester.pumpAndSettle();

      final titleFields = find.widgetWithText(TextField, 'Nama / Toko');
      final amountFields = find.widgetWithText(TextField, 'Nominal');
      expect(titleFields, findsNWidgets(2));
      expect(amountFields, findsNWidgets(2));

      await tester.enterText(titleFields.at(0), 'Parkir Mall');
      await tester.enterText(amountFields.at(0), '15000');
      await tester.enterText(titleFields.at(1), 'Tol Cipularang');
      await tester.enterText(amountFields.at(1), '45000');
      await tester.pumpAndSettle();

      expect(find.text('Rp 60.000'), findsOneWidget);

      // Unify category across both items -> Transportasi
      await tester.tap(find.text('Seragamkan Kategori'));
      await tester.pumpAndSettle();
      expect(find.text('Seragamkan Kategori Semua Item'), findsOneWidget);

      await tester.tap(find.text('Transportasi').last);
      await tester.pumpAndSettle();

      expect(find.text('Transportasi'), findsAtLeastNWidgets(2));

      // Wait for SnackBar dismissal before tapping Simpan (2)
      await tester.pump(const Duration(seconds: 3));
      await tester.pumpAndSettle();

      // Tapping Simpan (2) opens Yes/No confirmation dialog, and confirming Yes
      // saves both items and closes CalculatorScreen back to Beranda.
      await tester.runAsync(() async {
        await tester.tap(find.text('Simpan (2)'));
        await tester.pump();
        await tester.pump(const Duration(milliseconds: 250));
        expect(find.text('Simpan ke Catatan?'), findsOneWidget);
        expect(find.text('Tidak'), findsOneWidget);
        expect(find.text('Ya, Simpan'), findsOneWidget);

        await tester.tap(find.text('Ya, Simpan'));
        await tester.pump();
        await Future<void>.delayed(const Duration(milliseconds: 400));
      });
      await tester.pumpAndSettle();

      expect(find.text('CatatSaku'), findsOneWidget);
      expect(find.text('Kalkulator Struk'), findsNothing);

      final savedAll = await tester.runAsync(() => db.getAllTransactions());
      expect(savedAll, isNotNull);
      expect(savedAll!.length, 2);
      expect(savedAll.fold<int>(0, (s, t) => s + t.amount), 60000);

      final transportCat =
          provider.categories.firstWhere((c) => c.name == 'Transportasi');
      expect(
        savedAll.every((t) => t.categoryId == transportCat.id),
        isTrue,
      );

      await tester.runAsync(() => db.close());
    });
  });
}
