import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:flutter_localizations/flutter_localizations.dart';

import 'core/errors.dart';
import 'core/sound.dart';
import 'data/db.dart';
import 'ui/theme.dart';
import 'widgets/common.dart';
import 'screens/exercises_screen.dart';
import 'screens/more_screen.dart';
import 'screens/nutrition_screen.dart';
import 'screens/today_screen.dart';
import 'screens/weight_screen.dart';

void main() {
  runGuarded(() async {
    WidgetsFlutterBinding.ensureInitialized();
    installErrorHandlers();
    await ErrorLog.init();
    final db = AppDb();
    try {
      Sound.enabled = (await db.getSetting('sound')) != 'off';
    } catch (e, s) {
      ErrorLog.add(e, s, where: 'settings');
    }
    runApp(GymApp(db: db));
  });
}

class GymApp extends StatelessWidget {
  final AppDb db;
  final ThemeMode themeMode;
  const GymApp({super.key, required this.db, this.themeMode = ThemeMode.system});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'تمريني',
      debugShowCheckedModeBanner: false,
      locale: const Locale('ar'),
      supportedLocales: const [Locale('ar'), Locale('en')],
      localizationsDelegates: const [
        GlobalMaterialLocalizations.delegate,
        GlobalWidgetsLocalizations.delegate,
        GlobalCupertinoLocalizations.delegate,
      ],
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: themeMode,
      scrollBehavior: const SmoothScroll(),
      home: HomeShell(db: db),
    );
  }
}

class HomeShell extends StatefulWidget {
  final AppDb db;
  const HomeShell({super.key, required this.db});
  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> with SingleTickerProviderStateMixin {
  int _tab = 0;
  late final AnimationController _fade =
      AnimationController(vsync: this, duration: const Duration(milliseconds: 220), value: 1);

  @override
  void dispose() {
    _fade.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final pages = [
      TodayScreen(db: widget.db),
      NutritionScreen(db: widget.db),
      WeightScreen(db: widget.db),
      ExercisesScreen(db: widget.db),
      MoreScreen(db: widget.db),
    ];
    return Scaffold(
      body: SafeArea(
        bottom: false,
        child: Constrained(
          child: FadeTransition(
            opacity: CurvedAnimation(parent: _fade, curve: Curves.easeOut),
            child: IndexedStack(index: _tab, children: pages),
          ),
        ),
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: context.c.hairline, width: 0.6))),
        child: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: (i) {
          if (i != _tab) HapticFeedback.selectionClick();
          setState(() => _tab = i);
          _fade.forward(from: 0.3);
        },
        destinations: const [
          NavigationDestination(
              icon: Icon(Icons.fitness_center_outlined), selectedIcon: Icon(Icons.fitness_center), label: 'تمرين اليوم'),
          NavigationDestination(icon: Icon(Icons.restaurant_outlined), selectedIcon: Icon(Icons.restaurant), label: 'الأكل'),
          NavigationDestination(
              icon: Icon(Icons.monitor_weight_outlined), selectedIcon: Icon(Icons.monitor_weight), label: 'جسمي'),
          NavigationDestination(icon: Icon(Icons.menu_book_outlined), selectedIcon: Icon(Icons.menu_book), label: 'الحركات'),
          NavigationDestination(icon: Icon(Icons.tune_outlined), selectedIcon: Icon(Icons.tune), label: 'المزيد'),
        ],
        ),
      ),
    );
  }
}
