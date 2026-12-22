import 'package:flutter/material.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../widgets/app_drawer.dart';
import '../widgets/voice_order_sheet.dart';
import 'architect_screen.dart';
import 'deeper_level_screen.dart';
import 'dream_screen.dart';
import 'reality_check_screen.dart';

/// The main shell: one AppBar, a Drawer and four bottom tabs.
class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  int _selectedIndex = 0; // which tab is showing

  // These two lists are in the same order as the bottom bar items.
  static const _titles = [
    'The Dream',
    'Deeper Level',
    'The Architect',
    'Reality Check',
  ];
  static const _screens = [
    DreamScreen(),
    DeeperLevelScreen(),
    ArchitectScreen(),
    RealityCheckScreen(),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        title: Text(context.tr(_titles[_selectedIndex])),
        actions: [
          if (_selectedIndex == 0)
            IconButton(
              tooltip: context.tr('Voice order'),
              icon: const Icon(Icons.mic),
              onPressed: () => showModalBottomSheet<void>(
                context: context,
                isScrollControlled: true,
                useSafeArea: true,
                builder: (context) => const VoiceOrderSheet(),
              ),
            ),
          if (_selectedIndex == 0)
            IconButton(
              tooltip: context.tr('Search coins'),
              icon: const Icon(Icons.search),
              onPressed: () => Navigator.pushNamed(context, AppRoutes.search),
            ),
        ],
      ),
      drawer: const AppDrawer(), // adds the menu button to the AppBar
      body: _screens[_selectedIndex],
      bottomNavigationBar: BottomNavigationBar(
        // "fixed" keeps all four labels visible (the default hides them).
        type: BottomNavigationBarType.fixed,
        currentIndex: _selectedIndex,
        // setState rebuilds the screen with the newly selected tab.
        onTap: (index) => setState(() => _selectedIndex = index),
        items: [
          BottomNavigationBarItem(
            icon: Icon(Icons.candlestick_chart),
            label: context.tr('The Dream'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.layers),
            label: context.tr('Deeper Level'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.architecture),
            label: context.tr('The Architect'),
          ),
          BottomNavigationBarItem(
            icon: Icon(Icons.pie_chart),
            label: context.tr('Reality Check'),
          ),
        ],
      ),
    );
  }
}
