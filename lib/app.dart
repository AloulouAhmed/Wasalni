// Root widget: loads the bundled data, then shows the three tabs.

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import 'data/app_data.dart';
import 'ui/screens/about_screen.dart';
import 'ui/screens/planner_screen.dart';
import 'ui/screens/saved_screen.dart';
import 'ui/style.dart';

class WasalniApp extends StatelessWidget {
  const WasalniApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(title: 'Wasalni', debugShowCheckedModeBanner: false, theme: buildTheme(), home: const _Loader());
  }
}

/// Shows a branded splash while assets/network.json and places.json load.
class _Loader extends StatefulWidget {
  const _Loader();

  @override
  State<_Loader> createState() => _LoaderState();
}

class _LoaderState extends State<_Loader> {
  late final Future<AppData> _future = AppData.load();

  @override
  Widget build(BuildContext context) {
    return FutureBuilder<AppData>(
      future: _future,
      builder: (context, snapshot) {
        if (snapshot.hasError) {
          return Scaffold(
            body: Center(
              child: Padding(
                padding: const EdgeInsets.all(Space.xxl),
                child: Text('Erreur de chargement des données :\n${snapshot.error}', textAlign: TextAlign.center),
              ),
            ),
          );
        }
        if (!snapshot.hasData) return const _Splash();
        return HomeShell(data: snapshot.data!);
      },
    );
  }
}

class _Splash extends StatelessWidget {
  const _Splash();

  @override
  Widget build(BuildContext context) {
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Container(
        decoration: const BoxDecoration(
          gradient: LinearGradient(
            colors: [AppColors.nightBlueDark, AppColors.nightBlue, Color(0xFF1B6A80)],
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
          ),
        ),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Container(
                width: 84,
                height: 84,
                decoration: BoxDecoration(
                  color: Colors.white.withValues(alpha: 0.12),
                  borderRadius: BorderRadius.circular(24),
                ),
                child: const Icon(Icons.near_me_rounded, color: Colors.white, size: 44),
              ),
              const SizedBox(height: Space.xl),
              const Text(
                'Wasalni',
                style: TextStyle(
                  color: Colors.white,
                  fontSize: 34,
                  fontWeight: FontWeight.w800,
                  letterSpacing: -0.8,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: Space.xs),
              Text(
                'Transport public · Grand Tunis',
                style: TextStyle(
                  color: Colors.white.withValues(alpha: 0.75),
                  fontSize: 14,
                  fontWeight: FontWeight.w500,
                  decoration: TextDecoration.none,
                ),
              ),
              const SizedBox(height: 40),
              const SizedBox(
                width: 28,
                height: 28,
                child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2.5),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Bottom navigation: Itinéraire / Mes trajets / À propos.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key, required this.data});
  final AppData data;

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _tab = 0;
  final _plannerKey = GlobalKey<PlannerScreenState>();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(
        index: _tab,
        children: [
          PlannerScreen(key: _plannerKey, data: widget.data),
          SavedScreen(
            visible: _tab == 1,
            onOpen: (trip) {
              _plannerKey.currentState?.loadTrip(trip);
              setState(() => _tab = 0);
            },
          ),
          AboutScreen(data: widget.data),
        ],
      ),
      bottomNavigationBar: DecoratedBox(
        decoration: const BoxDecoration(
          border: Border(top: BorderSide(color: AppColors.outline)),
        ),
        child: NavigationBar(
          selectedIndex: _tab,
          onDestinationSelected: (i) => setState(() => _tab = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.explore_outlined),
              selectedIcon: Icon(Icons.explore_rounded),
              label: 'Itinéraire',
            ),
            NavigationDestination(
              icon: Icon(Icons.bookmark_border_rounded),
              selectedIcon: Icon(Icons.bookmark_rounded),
              label: 'Mes trajets',
            ),
            NavigationDestination(
              icon: Icon(Icons.info_outline_rounded),
              selectedIcon: Icon(Icons.info_rounded),
              label: 'À propos',
            ),
          ],
        ),
      ),
    );
  }
}
