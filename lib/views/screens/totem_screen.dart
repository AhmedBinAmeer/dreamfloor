import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// Totem: learning mode. Opened from the Drawer.
class TotemScreen extends StatelessWidget {
  const TotemScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar adds a back button automatically for a pushed route.
      appBar: AppBar(title: const Text('Totem')),
      body: const PlaceholderView(
        icon: Icons.school,
        title: 'Learning mode',
        message: 'Guided lessons and a first-trade walkthrough. Coming soon.',
      ),
    );
  }
}
