import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// The Kick: price alerts. Opened from the Drawer.
class KickScreen extends StatelessWidget {
  const KickScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      // AppBar adds a back button automatically for a pushed route.
      appBar: AppBar(title: const Text('The Kick')),
      body: const PlaceholderView(
        icon: Icons.notifications,
        title: 'Price alerts',
        message: 'Get notified when a price crosses your target. Coming soon.',
      ),
    );
  }
}
