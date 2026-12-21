import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// App settings. Opened from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar adds a back button automatically for a pushed route.
      appBar: AppBar(title: const Text('Settings')),
      body: const PlaceholderView(
        icon: Icons.settings,
        title: 'Preferences',
        message: 'Theme and wallet options. Coming soon.',
      ),
    );
  }
}
