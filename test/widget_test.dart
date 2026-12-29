import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:money_tracker/app.dart';
import 'package:money_tracker/data/app_database.dart';
import 'package:money_tracker/models/transaction_model.dart';
import 'package:money_tracker/models/transaction_type.dart';
import 'package:money_tracker/providers/money_provider.dart';
import 'package:money_tracker/screens/backup_screen.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

void main() {
  setUpAll(() {
    sqfliteFfiInit();
    databaseFactory = databaseFactoryFfi;
  });

  testWidgets(
      'CatatSaku 4-tab nav, AppBar calculator icon, language switch, and erase flow work',
      (WidgetTester tester) async {
    final db = AppDatabase.forTest(inMemoryDatabasePath);
    final provider = MoneyProvider(database: db);

    await tester.runAsync(() async {
      await provider.init();
      final d = DateTime(2025, 12, 19);
      await db.insertTransaction(
        TransactionModel(
          type: TransactionType.expense,
          amount: 25000,
          title: 'Bakso Desember',
          date: d,
          createdAt: d,
          updatedAt: d,
        ),
      );
      await provider.refresh();
    });

    await tester.pumpWidget(
      MoneyTrackerApp(
        providerOverride: provider,
        autoInit: false,
      ),
    );
    await tester.pumpAndSettle();

    expect(find.text('CatatSaku'), findsOneWidget);
    expect(find.text('Selisih Saldo Bulan Ini'), findsOneWidget);
    expect(find.byIcon(Icons.calculate_outlined), findsOneWidget);
    // Bottom NavigationBar should only have 4 clean destinations (no Kalkulator text)
    expect(find.byType(NavigationDestination), findsNWidgets(4));

    // Switch to Pengaturan tab
    await tester.tap(find.text('Pengaturan'));
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan & Backup'), findsOneWidget);
    expect(find.text('Tampilan & Bahasa'), findsOneWidget);
    expect(find.text('Bahasa Aplikasi'), findsOneWidget);

    // Switch language to English and verify reactive UI translation
    await tester.runAsync(() async {
      await tester.tap(find.text('English'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Settings & Backup'), findsOneWidget);
    expect(find.text('App Language'), findsOneWidget);
    expect(find.text('Export to CSV'), findsOneWidget);

    // Switch back to Bahasa
    await tester.runAsync(() async {
      await tester.tap(find.text('Bahasa'));
      await Future<void>.delayed(const Duration(milliseconds: 50));
    });
    await tester.pumpAndSettle();
    expect(find.text('Pengaturan & Backup'), findsOneWidget);

    // Scroll down to Danger Zone and verify multi-step erase safety flow
    await tester.drag(find.byType(ListView), const Offset(0, -450));
    await tester.pumpAndSettle();
    expect(find.text('Hapus Seluruh Data'), findsOneWidget);

    await tester.tap(find.text('Hapus Seluruh Data'));
    await tester.pumpAndSettle();

    expect(find.text('Backup Data Dulu'), findsOneWidget);
    expect(find.text('Ya, Lanjutkan'), findsOneWidget);

    await tester.tap(find.text('Ya, Lanjutkan'));
    await tester.pumpAndSettle();

    expect(find.text('Konfirmasi Terakhir'), findsOneWidget);
    expect(find.text(BackupScreen.eraseConfirmationPhrase), findsOneWidget);

    // Wrong case must NOT enable Hapus Permanen
    await tester.enterText(
      find.byType(TextField).last,
      BackupScreen.eraseConfirmationPhrase.toLowerCase(),
    );
    await tester.pump();
    final disabledBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Hapus Permanen'),
    );
    expect(disabledBtn.onPressed, isNull);

    // Exact case enables Hapus Permanen
    await tester.enterText(
      find.byType(TextField).last,
      BackupScreen.eraseConfirmationPhrase,
    );
    await tester.pump();
    final enabledBtn = tester.widget<FilledButton>(
      find.widgetWithText(FilledButton, 'Hapus Permanen'),
    );
    expect(enabledBtn.onPressed, isNotNull);

    await tester.runAsync(() => db.close());
  });
}
