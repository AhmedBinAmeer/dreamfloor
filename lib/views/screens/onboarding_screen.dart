import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../viewmodels/settings_view_model.dart';

/// Three swipeable pages shown on first launch (and again from Totem).
class OnboardingScreen extends StatefulWidget {
  const OnboardingScreen({super.key});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> {
  static const _pages = [
    (
      Icons.nights_stay,
      'Paper trading',
      'In The Dream you buy and sell at live market prices with '
          '100,000 virtual USDT. Nothing you do costs real money.',
    ),
    (
      Icons.layers,
      'Backtesting',
      'Deeper Level replays old prices and lets a strategy trade them, '
          'so you can see how your rules would have done.',
    ),
    (
      Icons.school,
      'Your first trade',
      'Tap a coin, press Buy, choose an amount and confirm. '
          'Then open Reality Check to see how it is going.',
    ),
  ];

  final _controller = PageController(); // moves between the pages
  int _page = 0;

  @override
  void dispose() {
    _controller.dispose();
    super.dispose();
  }

  Future<void> _finish() async {
    final navigator = Navigator.of(context);
    await context.read<SettingsViewModel>().finishOnboarding();
    if (!mounted) return;
    // Opened from Totem: go back. First launch: go on to the app.
    if (navigator.canPop()) {
      navigator.pop();
    } else {
      navigator.pushReplacementNamed(AppRoutes.home);
    }
  }

  @override
  Widget build(BuildContext context) {
    final isLast = _page == _pages.length - 1;
    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Align(
              alignment: AlignmentDirectional.centerEnd,
              child: TextButton(
                onPressed: _finish,
                child: Text(context.tr('Skip')),
              ),
            ),
            Expanded(
              // PageView gives the swipe gesture.
              child: PageView(
                controller: _controller,
                onPageChanged: (index) => setState(() => _page = index),
                children: [
                  for (final (icon, title, text) in _pages)
                    _buildPage(context, icon, title, text),
                ],
              ),
            ),
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                for (var i = 0; i < _pages.length; i++)
                  Container(
                    width: i == _page ? 24 : 8, // the current dot is longer
                    height: 8,
                    margin: const EdgeInsets.symmetric(horizontal: 4),
                    decoration: BoxDecoration(
                      color: i == _page
                          ? context.colors.primary
                          : context.colors.onSurfaceVariant,
                      borderRadius: BorderRadius.circular(4),
                    ),
                  ),
              ],
            ),
            Padding(
              padding: const EdgeInsets.all(16),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton(
                  onPressed: isLast
                      ? _finish
                      : () => _controller.nextPage(
                          duration: const Duration(milliseconds: 300),
                          curve: Curves.easeOut,
                        ),
                  child: Text(
                    isLast ? context.tr('Get started') : context.tr('Next'),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildPage(
    BuildContext context,
    IconData icon,
    String title,
    String text,
  ) {
    return Center(
      // Scrolls instead of overflowing in landscape.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          children: [
            Icon(icon, size: 96, color: context.colors.primary),
            const SizedBox(height: 24),
            Text(
              context.tr(title),
              style: Theme.of(context).textTheme.titleLarge,
            ),
            const SizedBox(height: 12),
            Text(context.tr(text), textAlign: TextAlign.center),
          ],
        ),
      ),
    );
  }
}
