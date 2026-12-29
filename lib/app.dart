import 'package:material_ui/material_ui.dart';
import 'package:provider/provider.dart';

import 'providers/money_provider.dart';
import 'screens/home_screen.dart';

class MoneyTrackerApp extends StatelessWidget {
  final MoneyProvider? providerOverride;
  final bool autoInit;

  const MoneyTrackerApp({
    super.key,
    this.providerOverride,
    this.autoInit = true,
  });

  @override
  Widget build(BuildContext context) {
    const seedColor = Color(0xFF0F766E);

    return ChangeNotifierProvider<MoneyProvider>(
      create: (_) {
        final provider = providerOverride ?? MoneyProvider();
        if (autoInit) {
          provider.init();
        }
        return provider;
      },
      child: Consumer<MoneyProvider>(
        builder: (context, provider, _) {
          return MaterialApp(
            title: 'CatatSaku',
            debugShowCheckedModeBanner: false,
            locale: provider.locale,
            supportedLocales: const [
              Locale('id'),
              Locale('en'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            themeMode: provider.themeMode,
            theme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.light,
              ),
              inputDecorationTheme: InputDecorationTheme(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            darkTheme: ThemeData(
              useMaterial3: true,
              colorScheme: ColorScheme.fromSeed(
                seedColor: seedColor,
                brightness: Brightness.dark,
              ),
              inputDecorationTheme: InputDecorationTheme(
                border: OutlineInputBorder(
                  borderRadius: BorderRadius.circular(12),
                ),
              ),
            ),
            home: const HomeScreen(),
          );
        },
      ),
    );
  }
}
