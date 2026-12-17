import 'package:flutter/material.dart';

import '../features/reports/presentation/screens/reports_screen.dart';
import '../features/settings/presentation/screens/settings_screen.dart';
import '../features/visits/presentation/screens/add_visit_screen.dart';
import '../features/visits/presentation/screens/today_screen.dart';
import '../features/visits/presentation/screens/unsynced_screen.dart';
import 'theme/app_colors.dart';

/// Configures the application theme and root navigation shell.
class FieldVisitApp extends StatelessWidget {
  /// Creates the ID8NXT app.
  const FieldVisitApp({super.key});

  /// Builds the Material 3 app.
  @override
  Widget build(BuildContext context) => MaterialApp(
    title: 'FieldLog',
    debugShowCheckedModeBanner: false,
    theme: ThemeData(
      useMaterial3: true,
      fontFamily: 'Inter',
      colorScheme:
          ColorScheme.fromSeed(
            seedColor: brandBlue,
            surface: Colors.white,
          ).copyWith(
            primary: brandBlue,
            onPrimary: Colors.white,
            secondary: const Color(0xff4d5b94),
            error: errorRed,
            surface: Colors.white,
          ),
      scaffoldBackgroundColor: appBackground,
      filledButtonTheme: FilledButtonThemeData(
        style: FilledButton.styleFrom(
          backgroundColor: headerNavy,
          foregroundColor: Colors.white,
          minimumSize: const Size.fromHeight(52),
          padding: const EdgeInsets.symmetric(horizontal: 22, vertical: 14),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      outlinedButtonTheme: OutlinedButtonThemeData(
        style: OutlinedButton.styleFrom(
          backgroundColor: Colors.white,
          foregroundColor: headerNavy,
          side: BorderSide.none,
          minimumSize: const Size.fromHeight(50),
          padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 13),
          shape: const StadiumBorder(),
          textStyle: const TextStyle(fontWeight: FontWeight.w700),
        ),
      ),
      cardTheme: const CardThemeData(
        color: Colors.white,
        elevation: 0,
        shape: RoundedRectangleBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
        ),
      ),
      inputDecorationTheme: const InputDecorationTheme(
        filled: true,
        fillColor: Colors.white,
        contentPadding: EdgeInsets.symmetric(horizontal: 16, vertical: 16),
        border: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xffc4c5d7)),
        ),
        enabledBorder: OutlineInputBorder(
          borderRadius: BorderRadius.all(Radius.circular(12)),
          borderSide: BorderSide(color: Color(0xffc4c5d7)),
        ),
      ),
      textTheme: const TextTheme(
        headlineSmall: TextStyle(fontSize: 24, fontWeight: FontWeight.w700),
        titleLarge: TextStyle(fontSize: 18, fontWeight: FontWeight.w700),
        titleMedium: TextStyle(fontSize: 16, fontWeight: FontWeight.w600),
        bodyMedium: TextStyle(fontSize: 14),
        labelMedium: TextStyle(fontSize: 12, fontWeight: FontWeight.w600),
      ),
    ),
    home: const HomeShell(),
  );
}

/// Hosts Logs, Unsynced, Reports, Settings, and the centered Add Visit action.
class HomeShell extends StatefulWidget {
  /// Creates the bottom navigation shell.
  const HomeShell({super.key});

  /// Creates state for selected navigation destination.
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int tab = 0;
  final pages = const [
    TodayScreen(),
    UnsyncedScreen(),
    ReportsScreen(),
    SettingsScreen(),
  ];
  final items = const [
    (Icons.receipt_long_outlined, Icons.receipt_long, 'Logs'),
    (Icons.cloud_off_outlined, Icons.cloud_off, 'Unsynced'),
    (Icons.assessment_outlined, Icons.assessment, 'Reports'),
    (Icons.settings_outlined, Icons.settings, 'Settings'),
  ];

  /// Builds the app body, center action, and bottom destinations.
  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: pages[tab]),
    floatingActionButtonLocation: FloatingActionButtonLocation.centerDocked,
    floatingActionButton: FloatingActionButton(
      heroTag: 'add-visit-fab',
      backgroundColor: const Color(0xffdfe7f1),
      foregroundColor: headerNavy,
      shape: const CircleBorder(),
      elevation: 4,
      onPressed: () => Navigator.of(
        context,
      ).push(MaterialPageRoute<void>(builder: (_) => const AddVisitScreen())),
      child: const Icon(Icons.add, size: 28),
    ),
    bottomNavigationBar: BottomAppBar(
      height: 76,
      color: headerNavy,
      elevation: 6,
      shape: const CircularNotchedRectangle(),
      notchMargin: 8,
      child: Row(
        children: [
          _navItem(0),
          _navItem(1),
          const SizedBox(width: 64),
          _navItem(2),
          _navItem(3),
        ],
      ),
    ),
  );

  /// Builds one bottom navigation destination.
  Widget _navItem(int index) {
    final selected = tab == index;
    final item = items[index];
    return Expanded(
      child: InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => setState(() => tab = index),
        child: SizedBox(
          height: 64,
          child: Column(
            mainAxisAlignment: MainAxisAlignment.center,
            children: [
              Icon(
                selected ? item.$2 : item.$1,
                size: 22,
                color: selected ? Colors.white : const Color(0xffcbd5e1),
              ),
              const SizedBox(height: 3),
              Text(
                item.$3,
                style: TextStyle(
                  fontSize: 11,
                  fontWeight: selected ? FontWeight.w700 : FontWeight.w500,
                  color: selected ? Colors.white : const Color(0xffcbd5e1),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
