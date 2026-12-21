import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// The Architect tab: strategy builder. Has no Scaffold because HomeScreen provides it.
class ArchitectScreen extends StatelessWidget {
  const ArchitectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.architecture,
      title: 'Strategy builder',
      message: 'Build rule-based trading strategies. Coming soon.',
    );
  }
}
