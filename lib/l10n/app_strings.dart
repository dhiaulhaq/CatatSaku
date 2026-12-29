import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import '../models/transaction_type.dart';
import '../providers/money_provider.dart';

enum AppLanguage {
  id,
  en;

  String get code => name;

  Locale get locale => Locale(name);

  String get label => switch (this) {
        AppLanguage.id => 'Indonesia',
        AppLanguage.en => 'English',
      };

  static AppLanguage fromCode(String? code) {
    return code == 'en' ? AppLanguage.en : AppLanguage.id;
  }
}

class AppStrings {
  final AppLanguage language;

  const AppStrings(this.language);

  bool get isEn => language == AppLanguage.en;

  static AppStrings of(BuildContext context) =>
      context.watch<MoneyProvider>().strings;

  static AppStrings read(BuildContext context) =>
      context.read<MoneyProvider>().strings;

  String _t(String id, String en) => isEn ? en : id;

  // Navigation & Titles
  String get appName => 'CatatSaku';
  String get navHome => _t('Beranda', 'Home');
  String get navStats => _t('Statistik', 'Stats');
  String get navCategories => _t('Kategori', 'Categories');
  String get navSettings => _t('Pengaturan', 'Settings');

  String get titleStats => _t('Statistik', 'Statistics');
  String get titleCategories => _t('Kelola Kategori', 'Manage Categories');
  String get titleSettings => _t('Pengaturan & Backup', 'Settings & Backup');
  String get titleCalculator => _t('Kalkulator Struk', 'Receipt Calculator');
  String get tooltipCalculator => _t('Kalkulator Struk', 'Receipt Calculator');

  // Common actions
  String get record => _t('Catat', 'Add');
  String get save => _t('Simpan', 'Save');
  String get saveChanges => _t('Simpan Perubahan', 'Save Changes');
  String get saveTransaction => _t('Simpan Transaksi', 'Save Transaction');
  String get cancel => _t('Batal', 'Cancel');
  String get delete => _t('Hapus', 'Delete');
  String get edit => _t('Edit', 'Edit');
  String get add => _t('Tambah', 'Add');
  String get reset => _t('Reset', 'Reset');
  String get apply => _t('Terapkan', 'Apply');
  String get all => _t('Semua', 'All');
  String get expense => _t('Pengeluaran', 'Expense');
  String get income => _t('Pemasukan', 'Income');
  String get expenseShort => _t('Keluar', 'Out');
  String get incomeShort => _t('Masuk', 'In');
  String get uncategorized => _t('Tanpa Kategori', 'Uncategorized');
  String get offlineBadge => _t('Offline', 'Offline');

  String typeLabel(TransactionType type) =>
      type == TransactionType.income ? income : expense;

  String categoryDisplayName(String storedName) {
    if (!isEn) return storedName;
    const mapping = <String, String>{
      'Makanan & Minuman': 'Food & Drinks',
      'Belanja Harian': 'Daily Shopping',
      'Transportasi': 'Transportation',
      'Tagihan & Utilitas': 'Bills & Utilities',
      'Kesehatan': 'Health',
      'Hiburan': 'Entertainment',
      'Lainnya': 'Others',
      'Gaji': 'Salary',
      'Freelance & Bisnis': 'Freelance & Business',
      'Bonus & Hadiah': 'Bonus & Gift',
      'Investasi': 'Investment',
      'Pemasukan Lainnya': 'Other Income',
    };
    return mapping[storedName] ?? storedName;
  }

  // Date formatting
  String formatShortDate(DateTime date) {
    final months = isEn
        ? const [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'May',
            'Jun',
            'Jul',
            'Aug',
            'Sep',
            'Oct',
            'Nov',
            'Dec',
          ]
        : const [
            'Jan',
            'Feb',
            'Mar',
            'Apr',
            'Mei',
            'Jun',
            'Jul',
            'Agu',
            'Sep',
            'Okt',
            'Nov',
            'Des',
          ];
    return '${date.day} ${months[date.month - 1]} ${date.year}';
  }

  String formatMonthYear(DateTime date) {
    final months = isEn
        ? const [
            'January',
            'February',
            'March',
            'April',
            'May',
            'June',
            'July',
            'August',
            'September',
            'October',
            'November',
            'December',
          ]
        : const [
            'Januari',
            'Februari',
            'Maret',
            'April',
            'Mei',
            'Juni',
            'Juli',
            'Agustus',
            'September',
            'Oktober',
            'November',
            'Desember',
          ];
    return '${months[date.month - 1]} ${date.year}';
  }

  // Dashboard
  String get prevMonthTooltip => _t('Bulan sebelumnya', 'Previous month');
  String get nextMonthTooltip => _t('Bulan berikutnya', 'Next month');
  String get dateRangeFilterTooltip =>
      _t('Filter rentang tanggal', 'Date range filter');
  String get dateRangeFilterActive =>
      _t('Filter rentang tanggal aktif', 'Custom date range active');
  String get pickDateRangeTitle =>
      _t('Pilih Rentang Tanggal', 'Select Date Range');
  String get pickStatsDateRangeTitle =>
      _t('Pilih Rentang Tanggal Statistik', 'Select Statistics Date Range');
  String get balanceThisMonth =>
      _t('Selisih Saldo Bulan Ini', 'Monthly Net Balance');
  String get balanceSelectedRange =>
      _t('Selisih Saldo (Rentang Terpilih)', 'Net Balance (Selected Range)');
  String get photoReceiptBtn => _t('Foto Struk', 'Camera Scan');
  String get galleryReceiptBtn => _t('Struk Galeri', 'From Gallery');
  String get searchHint => _t(
        'Cari di semua tanggal, judul, catatan, kategori...',
        'Search across all dates, titles, notes, categories...',
      );
  String get searchingAllHistory =>
      _t('Mencari di seluruh riwayat...', 'Searching full history...');
  String searchResultsCount(int count) => _t(
        'Hasil dari semua waktu: $count transaksi',
        'Results from all time: $count transactions',
      );
  String get emptySearchTitle =>
      _t('Tidak ada transaksi yang cocok', 'No matching transactions');
  String get emptyRangeTitle => _t(
        'Belum ada transaksi di rentang tanggal ini',
        'No transactions in this date range',
      );
  String get emptyMonthTitle =>
      _t('Belum ada transaksi bulan ini', 'No transactions this month');
  String get emptySearchSubtitle => _t(
        'Coba kata kunci lain untuk mencari di seluruh tanggal, bulan, dan tahun.',
        'Try another keyword to search across all dates, months, and years.',
      );
  String get emptyListSubtitle => _t(
        'Tekan tombol + untuk mencatat manual atau scan foto struk secara offline.',
        'Tap + to add manually or scan a receipt photo offline.',
      );

  // Stats
  String get totalLabel => _t('Total', 'Total');
  String get emptyExpenseStats => _t(
        'Belum ada pengeluaran pada periode ini.',
        'No expenses in this period.',
      );
  String get emptyIncomeStats => _t(
        'Belum ada pemasukan pada periode ini.',
        'No income in this period.',
      );
  String txCountAndPct(int count, double pct) => _t(
        '$count transaksi • ${pct.toStringAsFixed(1)}%',
        '$count transactions • ${pct.toStringAsFixed(1)}%',
      );

  // Transaction Form
  String get editTransactionTitle => _t('Edit Transaksi', 'Edit Transaction');
  String get addTransactionTitle => _t('Catat Transaksi', 'Add Transaction');
  String get amountLabel => _t('Nominal (Rp)', 'Amount (Rp)');
  String get amountShortLabel => _t('Nominal', 'Amount');
  String get amountRequiredError =>
      _t('Nominal harus lebih dari 0', 'Amount must be greater than 0');
  String get amountInvalidSnack =>
      _t('Masukkan nominal yang valid (> 0).', 'Enter a valid amount (> 0).');
  String get titleMerchantLabel =>
      _t('Judul / Nama Toko', 'Title / Store Name');
  String get titleMerchantHint => _t(
        'Contoh: Indomaret, Kopi Kenangan, Gaji Bulanan',
        'e.g., Supermarket, Coffee Shop, Monthly Salary',
      );
  String get transactionDateLabel =>
      _t('Tanggal Transaksi', 'Transaction Date');
  String get categoryLabel => _t('Kategori', 'Category');
  String get noteOptionalLabel =>
      _t('Catatan (opsional)', 'Note (optional)');
  String get noteHint =>
      _t('Tambahkan keterangan tambahan...', 'Add extra details...');
  String get autoScanCardTitle =>
      _t('Scan Struk Otomatis', 'Auto Scan Receipt');
  String get autoScanCardSubtitle => _t(
        'Foto dari kamera otomatis tersimpan di galeri HP Anda tanpa memakan ruang penyimpanan ganda.',
        'Camera photos are saved directly to your phone gallery without taking duplicate app storage.',
      );
  String get cameraBtn => _t('Kamera', 'Camera');
  String get fromGalleryBtn => _t('Dari Galeri', 'From Gallery');
  String get unlinkPhotoBtn => _t(
        'Lepas tautan foto (foto galeri tetap aman)',
        'Unlink photo (gallery photo stays safe)',
      );
  String get scanningReceiptTitle =>
      _t('Membaca teks struk...', 'Reading receipt text...');
  String get scanningReceiptSubtitle => _t(
        'Diproses langsung di perangkat tanpa internet',
        'Processed directly on your device without internet',
      );
  String get formAutoFilledTitle => _t(
        'Form terisi otomatis dari struk',
        'Form auto-filled from receipt',
      );
  String get formManualAmountTitle => _t(
        'Teks terbaca, nominal perlu diisi manual',
        'Text read, please enter amount manually',
      );
  String get tapToViewReadText => _t(
        'Ketuk untuk melihat teks yang terbaca dari struk',
        'Tap to view text read from receipt',
      );
  String get noTextRead =>
      _t('(Tidak ada teks terbaca)', '(No text recognized)');
  String scanDetectedSnack(String formattedAmount, TransactionType type) => _t(
        'Nominal terdeteksi: $formattedAmount (${typeLabel(type)}). Periksa lalu simpan.',
        'Amount detected: $formattedAmount (${typeLabel(type)}). Review and save.',
      );
  String get scanNoAmountSnack => _t(
        'Struk tertaut dari galeri, tetapi nominal belum terbaca jelas. Silakan isi manual.',
        'Receipt linked from gallery, but amount was unclear. Please enter manually.',
      );
  String scanFailedSnack(Object err) =>
      _t('Gagal memindai struk: $err', 'Failed to scan receipt: $err');

  // Transaction Detail
  String get detailTitle => _t('Detail Transaksi', 'Transaction Details');
  String get deleteTxDialogTitle =>
      _t('Hapus Transaksi?', 'Delete Transaction?');
  String get deleteTxDialogBody => _t(
        'Catatan transaksi ini akan dihapus dari aplikasi. Jika ada foto struk tertaut, foto asli di galeri HP Anda TIDAK ikut terhapus.',
        'This transaction record will be removed from the app. Any linked receipt photo in your phone gallery will NOT be deleted.',
      );
  String get dateLabel => _t('Tanggal', 'Date');
  String get noteLabel => _t('Catatan', 'Note');
  String get receiptSectionTitle =>
      _t('Foto Struk (dari Galeri)', 'Receipt Photo (from Gallery)');
  String get noReceiptLinked => _t(
        'Tidak ada foto struk yang ditautkan pada transaksi ini.',
        'No receipt photo linked to this transaction.',
      );
  String get zoomInLabel => _t('Perbesar', 'Zoom');
  String get receiptMissingTitle => _t(
        'Foto struk tidak lagi tersedia di galeri',
        'Receipt photo is no longer available in gallery',
      );
  String get receiptMissingSubtitle => _t(
        'Data nominal transaksi tetap aman. Foto mungkin sudah dihapus dari galeri perangkat atau izin galeri belum diberikan.',
        'Your transaction record is safe. The photo may have been deleted from your gallery or gallery permission was revoked.',
      );
  String get fullscreenReceiptTitle =>
      _t('Foto Struk (dari Galeri)', 'Receipt Photo (from Gallery)');
  String get fullscreenLoadFailed => _t(
        'Gagal memuat foto asli dari galeri.',
        'Failed to load original photo from gallery.',
      );

  // Categories Screen
  String addCategoryBtn(TransactionType type) => _t(
        'Tambah Kategori ${typeLabel(type)}',
        'Add ${typeLabel(type)} Category',
      );
  String get editCategoryTitle => _t('Edit Kategori', 'Edit Category');
  String get categoryNameLabel => _t('Nama Kategori', 'Category Name');
  String get categoryNameHint => _t(
        'Contoh: Kopi, Cicilan, Bonus Proyek',
        'e.g., Coffee, Installments, Project Bonus',
      );
  String get pickColorLabel => _t('Pilih Warna', 'Pick Color');
  String get pickIconLabel => _t('Pilih Ikon', 'Pick Icon');
  String get defaultCategorySub => _t('Kategori bawaan', 'Default category');
  String get customCategorySub => _t('Kategori custom', 'Custom category');
  String get deleteCategoryTitle => _t('Hapus Kategori?', 'Delete Category?');
  String deleteCategoryBody(String name) => _t(
        'Kategori "$name" akan dihapus. Transaksi lama yang memakai kategori ini tetap aman dan akan berstatus "Tanpa Kategori".',
        'Category "$name" will be deleted. Existing transactions using it remain safe as "Uncategorized".',
      );

  // Settings & Backup Screen
  String get privacyBannerTitle => _t(
        'CatatSaku — 100% Offline & Privat',
        'CatatSaku — 100% Offline & Private',
      );
  String get privacyBannerBody => _t(
        'Semua catatan tersimpan aman langsung di perangkat Anda tanpa perlu internet. Foto struk juga tidak disalin ulang dan tetap tersimpan rapi di galeri HP Anda.',
        'All records are stored safely on your device without needing internet. Receipt photos are never duplicated and remain in your phone gallery.',
      );
  String get appearanceSectionTitle =>
      _t('Tampilan & Bahasa', 'Appearance & Language');
  String get themeModeLabel =>
      _t('Mode Warna Aplikasi', 'App Color Theme');
  String get themeSystemTooltip =>
      _t('Ikuti Tema Sistem', 'Follow System Theme');
  String get themeLightTooltip => _t('Mode Terang', 'Light Mode');
  String get themeDarkTooltip => _t('Mode Gelap', 'Dark Mode');
  String get languageLabel => _t('Bahasa Aplikasi', 'App Language');

  String get backupSectionTitle =>
      _t('Export & Backup Lokal', 'Local Export & Backup');
  String get exportCsvTitle => _t('Export ke CSV', 'Export to CSV');
  String get exportCsvSubtitle => _t(
        'Cocok untuk dibuka di Excel / Google Sheets',
        'Ready to open in Excel / Google Sheets',
      );
  String get exportJsonTitle =>
      _t('Backup Lengkap (JSON)', 'Full Backup (JSON)');
  String get exportJsonSubtitle => _t(
        'Menyimpan seluruh kategori dan riwayat transaksi untuk dipulihkan nanti',
        'Saves all categories and transaction history for later restore',
      );
  String get restoreJsonTitle =>
      _t('Restore dari Backup JSON', 'Restore from JSON Backup');
  String get restoreJsonSubtitle => _t(
        'Pulihkan data transaksi dan kategori dari file .json di perangkat',
        'Restore transactions and categories from a local .json file',
      );
  String get restoreDialogTitle =>
      _t('Mode Restore Backup JSON', 'JSON Backup Restore Mode');
  String get restoreDialogBody => _t(
        'Pilih apakah data dari file backup ingin digabungkan dengan data saat ini atau mengganti seluruh data di aplikasi.',
        'Choose whether to merge backup data with existing records or replace all data in the app.',
      );
  String get mergeDataBtn => _t('Gabung Data', 'Merge Data');
  String get replaceAllBtn => _t('Ganti Semua', 'Replace All');
  String restoreSuccessSnack(int txCount, int catCount) => _t(
        'Restore berhasil: $txCount transaksi & $catCount kategori dimuat.',
        'Restore complete: $txCount transactions & $catCount categories loaded.',
      );
  String exportCsvError(Object err) =>
      _t('Gagal export CSV: $err', 'CSV export failed: $err');
  String exportJsonError(Object err) =>
      _t('Gagal membuat backup: $err', 'Backup creation failed: $err');
  String restoreError(Object err) =>
      _t('Gagal restore backup: $err', 'Backup restore failed: $err');

  // Danger Zone — Erase All Data
  String get dangerZoneTitle => _t('Zona Berbahaya', 'Danger Zone');
  String get eraseAllTitle => _t('Hapus Seluruh Data', 'Erase All Data');
  String get eraseAllSubtitle => _t(
        'Reset semua transaksi & kategori custom (memerlukan konfirmasi berlapis)',
        'Reset all transactions & custom categories (requires multi-step confirmation)',
      );
  String get eraseStep1Title =>
      _t('Hapus Seluruh Data?', 'Erase All Data?');
  String get eraseStep1Body => _t(
        'Tindakan ini akan menghapus SEMUA riwayat transaksi dan kategori custom Anda secara permanen dan TIDAK DAPAT dibatalkan.\n\n'
        'Foto struk asli di galeri HP Anda tetap aman dan tidak akan dihapus.\n\n'
        'Sangat disarankan untuk membuat Backup terlebih dahulu sebelum melanjutkan.',
        'This action will permanently delete ALL your transaction history and custom categories and CANNOT be undone.\n\n'
        'Original receipt photos in your phone gallery remain safe and will not be deleted.\n\n'
        'Creating a Backup first is strongly recommended before continuing.',
      );
  String get eraseStep1Cancel => _t('Tidak, Batal', 'No, Cancel');
  String get eraseStep1Backup => _t('Backup Data Dulu', 'Backup Data First');
  String get eraseStep1Proceed => _t('Ya, Lanjutkan', 'Yes, Continue');
  String get eraseStep2Title =>
      _t('Konfirmasi Terakhir', 'Final Confirmation');
  String get eraseStep2Body => _t(
        'Untuk memastikan Anda benar-benar sadar akan menghapus seluruh data, ketik kalimat berikut secara PERSIS (huruf besar dan kecil harus sama):',
        'To confirm you understand all data will be erased, type the following sentence EXACTLY (case-sensitive):',
      );
  String get eraseConfirmationPhrase => _t(
        'HAPUS semua data CatatSaku',
        'DELETE all CatatSaku data',
      );
  String get eraseInputLabel => _t(
        'Ketik kalimat konfirmasi di sini',
        'Type confirmation sentence here',
      );
  String get eraseHelperIdle => _t(
        'Perhatikan huruf besar dan kecil',
        'Pay attention to uppercase and lowercase letters',
      );
  String get eraseHelperMatch => _t(
        'Kalimat cocok. Tombol hapus aktif.',
        'Sentence matches. Delete button enabled.',
      );
  String get eraseHelperMismatch => _t(
        'Belum cocok (periksa besar-kecil huruf)',
        'Does not match yet (check letter casing)',
      );
  String get erasePermanentBtn => _t('Hapus Permanen', 'Erase Permanently');
  String get eraseDoneSnack => _t(
        'Seluruh data transaksi dan kategori custom telah dihapus permanen.',
        'All transactions and custom categories have been permanently erased.',
      );

  // Gallery Picker
  String get allPhotosAlbum => _t('Semua Foto', 'All Photos');
  String get pickMultiPhotosTitle =>
      _t('Pilih Banyak Foto Struk', 'Select Multiple Receipt Photos');
  String get pickSinglePhotoTitle =>
      _t('Pilih Foto Struk dari Galeri', 'Choose Receipt Photo from Gallery');
  String get pickAlbumHint => _t(
        'Pilih folder / album lokasi foto struk Anda',
        'Choose the folder / album containing your receipt photos',
      );
  String get galleryMultiHint => _t(
        'Ketuk banyak foto (bisa lintas folder) • Tahan foto untuk lihat penuh',
        'Tap multiple photos (across folders) • Long-press any photo to preview full size',
      );
  String get gallerySingleHint => _t(
        'Ketuk nama album di atas untuk pindah folder • Tahan foto untuk lihat penuh',
        'Tap album name above to switch folders • Long-press any photo to preview full size',
      );
  String get limitedAccessBanner => _t(
        'Akses galeri terbatas. Tambahkan foto lain jika struk belum muncul.',
        'Limited gallery access. Add more photos if your receipt is missing.',
      );
  String get manageBtn => _t('Kelola', 'Manage');
  String get noPhotoSelected =>
      _t('Belum ada foto dipilih', 'No photos selected');
  String selectedPhotosCount(int count) => _t(
        '$count foto struk dipilih',
        '$count receipt photos selected',
      );
  String maxSelectionSnack(int max) => _t(
        'Maksimal $max foto struk per pemilihan.',
        'Maximum $max receipt photos per selection.',
      );
  String processCountBtn(int count) =>
      count > 0 ? _t('Proses ($count)', 'Process ($count)') : _t('Proses', 'Process');
  String albumPhotoCount(int count) => _t('$count foto', '$count photos');
  String get galleryPermTitle =>
      _t('Izin Akses Galeri Dibutuhkan', 'Gallery Permission Required');
  String get galleryPermBody => _t(
        'Berikan izin galeri agar aplikasi dapat menampilkan folder foto dan membuka struk langsung dari galeri perangkat Anda.',
        'Allow gallery access so the app can browse your photo folders and open receipts directly from your device gallery.',
      );
  String get openSettingsBtn => _t('Buka Pengaturan', 'Open Settings');
  String get emptyAlbumText => _t(
        'Tidak ada foto ditemukan di album ini.',
        'No photos found in this album.',
      );
  String get previewPhotoTitle => _t('Pratinjau Foto', 'Photo Preview');
  String get selectThisPhotoBtn => _t('Pilih Foto', 'Select Photo');
  String get unselectPhotoBtn => _t('Batal Pilih', 'Deselect');

  // Calculator Screen
  String get calcHeroTitle =>
      _t('Kalkulator Struk Massal', 'Batch Receipt Calculator');
  String get calcHeroBody => _t(
        'Pilih banyak foto struk sekaligus (hingga 100 foto) dari galeri untuk dihitung otomatis secara offline, edit rincian & seragamkan kategori di satu halaman, lalu bagikan teks atau simpan ke catatan.',
        'Pick multiple receipt photos at once (up to 100 photos) from your gallery to total automatically offline, edit details & unify categories on one page, then share or save to your records.',
      );
  String get pickManyFromGalleryBtn =>
      _t('Pilih Banyak Struk dari Galeri', 'Pick Multiple Receipts from Gallery');
  String get manualBtn => _t('Manual', 'Manual');
  String get addGalleryShortBtn => _t('+ Galeri', '+ Gallery');
  String get addCameraShortBtn => _t('+ Kamera', '+ Camera');
  String get addManualShortBtn => _t('Manual', 'Manual');
  String get sessionTitleLabel => _t(
        'Judul Rincian (opsional untuk dibagikan)',
        'Summary Title (optional for sharing)',
      );
  String get sessionTitleHint => _t(
        'Contoh: Belanja Mingguan, Dinas Bandung',
        'e.g., Weekly Groceries, Business Trip',
      );
  String get unifyCategoryBtn =>
      _t('Seragamkan Kategori', 'Unify Category');
  String get unifyTypeBtn => _t('Seragamkan Tipe', 'Unify Type');
  String get cancelSessionBtn => _t('Batal', 'Cancel');
  String get unifyCategorySheetTitle => _t(
        'Seragamkan Kategori Semua Item',
        'Unify Category for All Items',
      );
  String unifyCategorySheetSub(int count) => _t(
        'Seluruh $count item akan memakai kategori & tipe yang dipilih.',
        'All $count items will use the selected category and type.',
      );
  String unifyCategoryAppliedSnack(int count, String catName, TransactionType type) =>
      _t(
        'Semua $count item diseragamkan ke kategori "$catName" (${typeLabel(type)}).',
        'All $count items unified to "$catName" (${typeLabel(type)}).',
      );
  String get unifyTypeDialogTitle =>
      _t('Seragamkan Tipe Transaksi', 'Unify Transaction Type');
  String unifyTypeDialogBody(int count) => _t(
        'Ubah semua $count item menjadi satu tipe yang sama:',
        'Set all $count items to the same type:',
      );
  String get allIncomeBtn => _t('Semua Pemasukan', 'All Income');
  String get allExpenseBtn => _t('Semua Pengeluaran', 'All Expenses');
  String unifyTypeAppliedSnack(int count, TransactionType type) => _t(
        'Semua $count item diubah ke ${typeLabel(type)}.',
        'All $count items changed to ${typeLabel(type)}.',
      );
  String processingBatchText(int current, int total) => total > 1
      ? _t(
          'Memproses struk $current dari $total...',
          'Processing receipt $current of $total...',
        )
      : _t('Membaca foto struk...', 'Reading receipt photo...');
  String batchDoneSnack(int okCount, int failCount, {bool cancelled = false}) {
    if (cancelled) {
      return _t(
        'Proses dibatalkan.',
        'Processing cancelled.',
      );
    }
    if (failCount > 0) {
      return _t(
        '$okCount struk diproses ($failCount gagal dibaca).',
        '$okCount receipts processed ($failCount failed to read).',
      );
    }
    return _t(
      '$okCount struk berhasil diproses secara offline.',
      '$okCount receipts processed offline.',
    );
  }

  String calcSummaryLabel({
    required bool isMixed,
    required bool hasIncome,
    required int count,
  }) {
    if (isMixed) {
      return _t('Selisih Bersih ($count item)', 'Net Balance ($count items)');
    }
    if (hasIncome) {
      return _t('Total Pemasukan ($count item)', 'Total Income ($count items)');
    }
    return _t('Total Pengeluaran ($count item)', 'Total Expenses ($count items)');
  }

  String needsCheckBadge(int count) =>
      _t('$count perlu cek', '$count to review');
  String get copyTooltip => _t('Salin teks rincian', 'Copy summary text');
  String get copiedSnack =>
      _t('Rincian teks disalin ke clipboard!', 'Summary text copied to clipboard!');
  String get shareBtn => _t('Bagikan', 'Share');
  String get savedBtn => _t('Tersimpan', 'Saved');
  String saveCountBtn(int count) => _t('Simpan ($count)', 'Save ($count)');
  String get noValidAmountSnack => _t(
        'Belum ada item dengan nominal > 0. Silakan isi nominal terlebih dahulu.',
        'No items have an amount > 0. Please enter amounts first.',
      );
  String get missingAmountDialogTitle =>
      _t('Ada Item Belum Bernominal', 'Some Items Have Zero Amount');
  String missingAmountDialogBody(int skipped, int valid) => _t(
        'Terdapat $skipped item dengan nominal Rp 0.\n\n'
        'Apakah Anda ingin menyimpan $valid item yang sudah valid saja, atau kembali untuk melengkapinya dulu?',
        'There are $skipped items with amount Rp 0.\n\n'
        'Would you like to save only the $valid valid items, or go back to fill them in first?',
      );
  String get confirmSaveBatchTitle =>
      _t('Simpan ke Catatan?', 'Save to Records?');
  String confirmSaveBatchBody(int count) => _t(
        'Apakah Anda yakin ingin menyimpan $count transaksi ini ke catatan CatatSaku?',
        'Are you sure you want to save these $count transactions to CatatSaku?',
      );
  String get noBtn => _t('Tidak', 'No');
  String get yesSaveBtn => _t('Ya, Simpan', 'Yes, Save');
  String get fillFirstBtn => _t('Lengkapi Dulu', 'Fill First');
  String saveValidItemsBtn(int valid) =>
      _t('Simpan $valid Item', 'Save $valid Items');
  String savedBatchSnack(int count) => _t(
        '$count transaksi berhasil disimpan ke catatan CatatSaku!',
        '$count transactions saved to CatatSaku!',
      );
  String saveBatchErrorSnack(Object err) =>
      _t('Gagal menyimpan ke catatan: $err', 'Failed to save records: $err');
  String get cancelCalcDialogTitle =>
      _t('Batalkan Hitungan Ini?', 'Cancel This Calculation?');
  String get cancelCalcDialogBody => _t(
        'Daftar item di kalkulator akan dikosongkan dan kembali ke tampilan awal. Foto asli di galeri dan catatan yang sudah tersimpan tidak terpengaruh.',
        'The current calculator list will be cleared and returned to the start screen. Gallery photos and already-saved records are unaffected.',
      );
  String get backToStartBtn => _t('Ya, Batalkan', 'Yes, Cancel');
  String get keepEditingBtn => _t('Lanjut Edit', 'Keep Editing');
  String get itemNameLabel => _t('Nama / Toko', 'Name / Store');
  String get fillAmountHelper => _t('Isi nominal', 'Enter amount');
  String get itemNoteHint => _t('Keterangan tambahan...', 'Additional note...');
  String get deleteItemTooltip => _t('Hapus item', 'Delete item');

  // Share formatter labels
  String get shareHeaderMixed =>
      _t('Rincian Keuangan — CatatSaku', 'Financial Summary — CatatSaku');
  String get shareHeaderIncome =>
      _t('Rincian Pemasukan — CatatSaku', 'Income Summary — CatatSaku');
  String get shareHeaderExpense =>
      _t('Rincian Pengeluaran — CatatSaku', 'Expense Summary — CatatSaku');
  String get shareTitlePrefix => _t('Judul', 'Title');
  String get shareDatePrefix => _t('Tanggal', 'Date');
  String get sharePeriodPrefix => _t('Periode', 'Period');
  String get shareTypePrefix => _t('Tipe', 'Type');
  String get shareCategoryPrefix => _t('Kategori', 'Category');
  String get shareAmountPrefix => _t('Nominal', 'Amount');
  String get shareNotePrefix => _t('Catatan', 'Note');
  String get shareTotalItems => _t('Total Item', 'Total Items');
  String get shareTotalExpense => _t('Total Pengeluaran', 'Total Expenses');
  String get shareTotalIncome => _t('Total Pemasukan', 'Total Income');
  String get shareNetDiff => _t('Selisih Bersih', 'Net Balance');
}
