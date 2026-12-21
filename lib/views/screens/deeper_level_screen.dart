import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// Deeper Level tab: backtesting. Has no Scaffold because HomeScreen provides it.
class DeeperLevelScreen extends StatelessWidget {
  const DeeperLevelScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.layers,
      title: 'Backtesting',
      message: 'Replay past candles and test a strategy on them. Coming soon.',
    );
  }
}
