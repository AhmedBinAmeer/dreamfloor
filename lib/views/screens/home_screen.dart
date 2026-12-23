import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/design_tokens.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../viewmodels/progress_view_model.dart';
import '../widgets/app_drawer.dart';
import '../widgets/celebration.dart';
import '../widgets/glass.dart';
import '../widgets/strategy_import.dart';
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

  // These lists are in the same order as the bottom bar items.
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
  // (outlined icon, filled icon when selected)
  static const _icons = [
    (Icons.candlestick_chart_outlined, Icons.candlestick_chart),
    (Icons.layers_outlined, Icons.layers),
    (Icons.architecture_outlined, Icons.architecture),
    (Icons.pie_chart_outline, Icons.pie_chart),
  ];

  void _select(int index) => setState(() => _selectedIndex = index);

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    final progress = context.watch<ProgressViewModel>();
    return LevelUpListener(
      levelUps: progress.levelUps,
      level: progress.progress.level,
      child: Scaffold(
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
        // Adds the menu button to the AppBar.
        drawer: AppDrawer(
          onOpenTab: _select,
          onScan: () => scanStrategy(context),
        ),
        // Fade-through between tabs: the old tab fades out while the new one
        // fades and grows in. The key tells AnimatedSwitcher the tab changed.
        body: AnimatedSwitcher(
          duration: still ? Duration.zero : Timing.normal,
          switchInCurve: AppCurves.enter,
          switchOutCurve: AppCurves.enter,
          transitionBuilder: (child, animation) => FadeTransition(
            opacity: animation,
            child: ScaleTransition(
              scale: Tween(begin: 0.97, end: 1.0).animate(animation),
              child: child,
            ),
          ),
          child: KeyedSubtree(
            key: ValueKey(_selectedIndex),
            child: _screens[_selectedIndex],
          ),
        ),
        bottomNavigationBar: _FloatingBar(
          index: _selectedIndex,
          count: _screens.length,
          // "fixed" keeps all four labels visible (the default hides them).
          bar: BottomNavigationBar(
            type: BottomNavigationBarType.fixed,
            currentIndex: _selectedIndex,
            // setState rebuilds the screen with the newly selected tab.
            onTap: _select,
            items: [
              for (var i = 0; i < _titles.length; i++)
                BottomNavigationBarItem(
                  icon: Icon(_icons[i].$1),
                  // Filled when selected, and it grows a little. Transform.scale
                  // only changes how it is drawn, not the layout, so the label
                  // does not move.
                  activeIcon: TweenAnimationBuilder<double>(
                    tween: Tween(begin: 1, end: 1.15),
                    duration: still ? Duration.zero : Timing.normal,
                    curve: AppCurves.enter,
                    builder: (context, scale, icon) =>
                        Transform.scale(scale: scale, child: icon),
                    child: Icon(_icons[i].$2),
                  ),
                  label: context.tr(_titles[i]),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

/// The bottom bar floating on glass, with a pill that slides to the
/// selected tab. The BottomNavigationBar itself is see-through, on top.
class _FloatingBar extends StatelessWidget {
  const _FloatingBar({
    required this.index,
    required this.count,
    required this.bar,
  });

  final int index, count;
  final Widget bar;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    return SafeArea(
      top: false,
      child: Padding(
        padding: const EdgeInsets.fromLTRB(Space.xs, 0, Space.xs, Space.sm),
        child: GlassSurface(
          borderRadius: BorderRadius.circular(Radii.lg),
          child: Stack(
            children: [
              // -1 is the first tab and 1 the last; "Directional" puts the
              // first tab on the right in Urdu, as the bar does.
              Positioned.fill(
                child: AnimatedAlign(
                  duration: still ? Duration.zero : Timing.normal,
                  curve: AppCurves.move,
                  alignment: AlignmentDirectional(
                    count == 1 ? 0 : -1 + 2 * index / (count - 1),
                    0,
                  ),
                  // One tab wide and the full height of the bar.
                  child: FractionallySizedBox(
                    widthFactor: 1 / count,
                    heightFactor: 1,
                    child: Padding(
                      // Thin at the sides, so a long label still fits.
                      padding: const EdgeInsets.symmetric(
                        horizontal: Space.xs / 2,
                        vertical: Space.xs,
                      ),
                      child: DecoratedBox(
                        key: const Key('tab-pill'),
                        decoration: BoxDecoration(
                          color: context.colors.primary.withValues(alpha: 0.14),
                          borderRadius: BorderRadius.circular(Radii.md),
                          border: Border.all(
                            color: context.colors.primary.withValues(
                              alpha: 0.35,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                ),
              ),
              // Inset, so the pill has room around the icon and the label.
              Padding(
                padding: const EdgeInsets.symmetric(vertical: Space.sm),
                child: bar,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
