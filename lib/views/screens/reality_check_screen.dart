import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// Reality Check tab: portfolio. Has no Scaffold because HomeScreen provides it.
class RealityCheckScreen extends StatelessWidget {
  const RealityCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.pie_chart,
      title: 'Portfolio and results',
      message: 'See your portfolio value, profit and loss, and history. Coming soon.',
    );
  }
}
