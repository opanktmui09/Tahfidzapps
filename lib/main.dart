import 'package:flutter/material.dart';

import 'core.dart';
import 'game_screens.dart';
import 'hafalan_screens.dart';
import 'ibu_screens.dart';
import 'quran_screens.dart';
import 'screens.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final app = AppState();
  await Future.wait([app.load(), QuranData.load()]);
  runApp(AppScope(notifier: app, child: const SusunAyatApp()));
}

class SusunAyatApp extends StatelessWidget {
  const SusunAyatApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Susun Ayat',
      debugShowCheckedModeBanner: false,
      theme: ThemeData(
        useMaterial3: true,
        colorScheme: ColorScheme.fromSeed(seedColor: kGreen, primary: kGreen),
        scaffoldBackgroundColor: kPaper,
        appBarTheme: const AppBarTheme(
          backgroundColor: kGreen,
          foregroundColor: Colors.white,
          titleTextStyle: TextStyle(color: Colors.white, fontSize: 20, fontWeight: FontWeight.w800),
        ),
      ),
      home: const Root(),
    );
  }
}

class Root extends StatelessWidget {
  const Root({super.key});

  @override
  Widget build(BuildContext context) {
    final app = AppScope.of(context);
    return app.me == null ? const ProfilesScreen() : const HomeShell();
  }
}

class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;

  Future<void> _select(int i) async {
    if (i == _tab) return;
    if (i == 3) {
      final ok = await askPin(context);
      if (!ok || !mounted) return;
    }
    setState(() => _tab = i);
  }

  @override
  Widget build(BuildContext context) {
    final pages = <Widget>[
      BerandaScreen(onOpenTab: _select),
      const QuranListScreen(),
      const MainScreen(),
      const IbuScreen(),
      SetelanScreen(onOpenTab: _select),
    ];
    return Scaffold(
      body: IndexedStack(index: _tab, children: pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _tab,
        onDestinationSelected: _select,
        backgroundColor: Colors.white,
        indicatorColor: kSoft,
        destinations: const [
          NavigationDestination(icon: Text('🏠', style: TextStyle(fontSize: 22)), label: 'Beranda'),
          NavigationDestination(icon: Text('📖', style: TextStyle(fontSize: 22)), label: 'Al-Quran'),
          NavigationDestination(icon: Text('🎮', style: TextStyle(fontSize: 22)), label: 'Main'),
          NavigationDestination(icon: Text('👩', style: TextStyle(fontSize: 22)), label: 'Mode Ibu'),
          NavigationDestination(icon: Text('⚙️', style: TextStyle(fontSize: 22)), label: 'Setelan'),
        ],
      ),
    );
  }
}
