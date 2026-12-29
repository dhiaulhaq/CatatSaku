import 'package:material_ui/material_ui.dart';

import '../l10n/app_strings.dart';
import 'backup_screen.dart';
import 'calculator_screen.dart';
import 'categories_screen.dart';
import 'dashboard_tab.dart';
import 'stats_tab.dart';
import 'transaction_form_screen.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0;

  static const _pages = [
    DashboardTab(),
    StatsTab(),
    CategoriesScreen(),
    BackupScreen(),
  ];

  void _openAddOptions() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const TransactionFormScreen(),
      ),
    );
  }

  void _openCalculator() {
    Navigator.of(context).push(
      MaterialPageRoute<void>(
        builder: (_) => const CalculatorScreen(),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final s = AppStrings.of(context);
    final titles = [
      s.appName,
      s.titleStats,
      s.titleCategories,
      s.titleSettings,
    ];

    return Scaffold(
      appBar: AppBar(
        title: Text(
          titles[_selectedIndex],
          style: const TextStyle(fontWeight: FontWeight.bold),
        ),
        centerTitle: false,
        actions: _selectedIndex == 0
            ? [
                IconButton(
                  tooltip: s.tooltipCalculator,
                  icon: const Icon(Icons.calculate_outlined),
                  onPressed: _openCalculator,
                ),
              ]
            : null,
      ),
      body: IndexedStack(
        index: _selectedIndex,
        children: _pages,
      ),
      floatingActionButton: _selectedIndex == 0
          ? FloatingActionButton.extended(
              onPressed: _openAddOptions,
              icon: const Icon(Icons.add_rounded),
              label: Text(s.record),
            )
          : null,
      bottomNavigationBar: NavigationBar(
        selectedIndex: _selectedIndex,
        onDestinationSelected: (idx) => setState(() => _selectedIndex = idx),
        destinations: [
          NavigationDestination(
            icon: const Icon(Icons.home_outlined),
            selectedIcon: const Icon(Icons.home_rounded),
            label: s.navHome,
          ),
          NavigationDestination(
            icon: const Icon(Icons.pie_chart_outline_rounded),
            selectedIcon: const Icon(Icons.pie_chart_rounded),
            label: s.navStats,
          ),
          NavigationDestination(
            icon: const Icon(Icons.category_outlined),
            selectedIcon: const Icon(Icons.category_rounded),
            label: s.navCategories,
          ),
          NavigationDestination(
            icon: const Icon(Icons.settings_outlined),
            selectedIcon: const Icon(Icons.settings_rounded),
            label: s.navSettings,
          ),
        ],
      ),
    );
  }
}
