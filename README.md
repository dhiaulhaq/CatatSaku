<p align="center">
  <img src="assets/icon/app_icon.png" alt="CatatSaku Icon" width="110" />
</p>

<h1 align="center">CatatSaku</h1>

<p align="center">
  A <strong>100% offline</strong>, privacy-first personal expense &amp; income tracker with <strong>automatic offline receipt scanning</strong>, a <strong>batch receipt calculator</strong>, and <strong>zero-duplication gallery photo references</strong>.
</p>

<p align="center">
  <img src="https://img.shields.io/badge/Version-v1.1.1%2B3-0F766E?style=flat-square" alt="Version" />
  <img src="https://img.shields.io/badge/Updated-December%2029%2C%202026-115E59?style=flat-square" alt="Updated" />
  <img src="https://img.shields.io/badge/Platform-Android%20%7C%20iOS-0284C7?style=flat-square" alt="Platforms" />
  <img src="https://img.shields.io/badge/Mode-100%25%20Offline-16A34A?style=flat-square" alt="Offline" />
</p>

---

## Latest Release Info

| Field | Details |
| :--- | :--- |
| **App Name** | CatatSaku |
| **Latest Version** | `v1.1.1+3` (`versionName: 1.1.1`, `versionCode: 3`) |
| **Last Updated** | December 29, 2026 |
| **Platforms** | Android & iOS (built with Flutter) |
| **Internet Required** | None (100% offline, no account, no server) |

### Changelog Summary
- **`v1.1.1+3` (Dec 29, 2026):** Refined Batch Receipt Calculator card layout (proportional portrait receipt preview on the left, vertically stacked input fields on the right), horizontally scrollable *Unify Category / Unify Type* bar, `Cancel ×` button placement in AppBar, and Save confirmation dialog that automatically returns to Home.
- **`v1.1.0+2` (Dec 29, 2026):** Added **Batch Receipt Calculator** (up to 100 photos at once with cancel support during processing and editing), moved Calculator icon to the Home AppBar (clean 4-tab bottom navigation), added **long-press fullscreen preview** in the gallery picker, added **bilingual support (Indonesian & English)**, and simplified user-facing copy.
- **`v1.0.0+1` (Nov 28, 2026):** Initial release — offline expense/income logging, automatic offline receipt scanning, cross-album gallery linking without duplicating files, monthly statistics & charts, custom categories, global search, custom date range filter, theme switcher (System/Light/Dark), CSV export, JSON backup/restore, and multi-step erase all data protection.

---

## Why CatatSaku?

- **100% Offline & Private:** Every transaction, category, and preference stays safely on your device — no cloud account, no server, and zero data leaves your phone.
- **Automatic Offline Receipt Scanning:** Automatically extracts totals, merchant names, dates, suggested categories, and distinguishes expenses vs. income (such as incoming transfer screenshots) directly on your device without internet.
- **Zero Duplicate Photo Storage:** Receipt images are never copied into internal app storage. CatatSaku links directly to your native device gallery (camera photos are saved straight to your gallery folder `Pictures/CatatSaku`), and your transaction records remain safe even if a photo is later deleted from the gallery.

---

## Key Features

### 1. Home Dashboard, Global Search & Custom Date Range Filter
- Instant overview of monthly net balance, total income, and total expenses.
- **Custom Date Range Filter** (e.g., Dec 19, 2025 – Jan 3, 2026) alongside quick monthly navigation.
- **Global Search** across all dates, months, and years (matches titles, notes, and categories).
- One-tap shortcuts for **Camera Scan**, **From Gallery**, **Add**, and the **Receipt Calculator** icon in the top-right AppBar.

### 2. Statistics & Category Breakdown
- Interactive donut chart for expenses and income.
- Ranked category breakdown with transaction count, totals, and progress percentages.
- Dynamically reflects either the active month or your selected custom date range.

### 3. Manual Entry & Automatic Receipt Scan
- Snap a photo with **Camera** or browse **all device gallery albums** (*All Photos*, *Camera*, *Screenshots*, *WhatsApp Images*, *Download*, etc.).
- **Long-press** any thumbnail in the gallery picker to inspect it full-screen with pinch-to-zoom before selecting.
- Auto-fills the form from the scanned receipt so you can review and save in seconds.

### 4. Batch Receipt Calculator (Up to 100 Photos)
- Pick multiple receipt photos at once (up to **100 photos** across albums) or add manual items to total automatically offline.
- Edit **Name/Store, Amount, Type (Out/In), Category, Date, and Note** for every item on a single page, while tapping the receipt preview on the left to zoom in.
- One-tap **Unify Category** and **Unify Type** actions to update all items at once.
- **Copy** or **Share** a cleanly formatted itemized text summary (ready for WhatsApp/chat), or **Save** all items directly into your CatatSaku records.

### 5. Custom Category Manager
- Includes 12 built-in categories for expenses & income, plus full support for adding, editing, and deleting custom categories with custom icons and colors.

### 6. Theme, Language, Local Backup & Data Safety
- **App Theme:** Follow System, Light Mode, or Dark Mode.
- **App Language:** Switch seamlessly between **Bahasa Indonesia** and **English**.
- **Local Export & Backup:** Export to **CSV** (Excel / Google Sheets ready), create a **Full Backup (.json)**, and **Restore** (merge or replace).
- **Erase All Data (Multi-Step Protection):** Prompts to back up first and requires manually typing an exact case-sensitive confirmation sentence before permanently clearing local records.

---

## Screenshots

| Home Dashboard (Light Mode) | Monthly Statistics | Batch Receipt Calculator |
| :---: | :---: | :---: |
| <img src="docs/screenshots/01_dashboard.png" alt="CatatSaku Home Dashboard" width="240" /> | <img src="docs/screenshots/02_statistics.png" alt="CatatSaku Statistics" width="240" /> | <img src="docs/screenshots/06_calculator.png" alt="Batch Receipt Calculator" width="240" /> |

| Add & Scan Receipt | Manage Categories | Settings & Backup (Dark Mode) |
| :---: | :---: | :---: |
| <img src="docs/screenshots/05_add_transaction.png" alt="Add Transaction" width="240" /> | <img src="docs/screenshots/03_categories.png" alt="Manage Categories" width="240" /> | <img src="docs/screenshots/04_settings_dark.png" alt="Settings Dark Mode" width="240" /> |

---

## Project Structure

```text
lib/
├── main.dart                         # App entry point
├── app.dart                          # MaterialApp, light/dark themes, and localization
├── l10n/
│   └── app_strings.dart              # English & Indonesian localization strings
├── models/                           # Transaction, category, receipt, and calculator models
├── data/                             # Local database, default categories, and backup/export service
├── services/                         # Offline receipt parser & gallery reference service
├── providers/                        # State management (MoneyProvider)
├── utils/                            # Currency formatter, category icons, and share text formatter
├── widgets/                          # Cross-album gallery picker, receipt preview, charts, summary card
└── screens/                          # Home, Stats, Calculator, Form, Detail, Categories, Settings screens
```

---

## Getting Started & Local Build

### Prerequisites
- Flutter SDK (latest stable)
- Android SDK (for Android builds) and/or Xcode + CocoaPods (for iOS builds)

### Commands
```bash
# 1. Install dependencies
flutter pub get

# 2. Run static analysis & tests
flutter analyze
flutter test

# 3. Run on a connected device or emulator
flutter run

# 4. Build lightweight split-per-ABI release APKs
flutter build apk --release --split-per-abi
```

Built APKs are located in `build/app/outputs/flutter-apk/` (`app-arm64-v8a-release.apk` for modern 64-bit Android devices).
