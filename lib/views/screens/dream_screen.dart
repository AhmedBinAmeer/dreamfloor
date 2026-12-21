import 'package:flutter/material.dart';

import '../widgets/placeholder_view.dart';

/// The Dream tab: paper trading. Has no Scaffold because HomeScreen provides it.
class DreamScreen extends StatelessWidget {
  const DreamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    return const PlaceholderView(
      icon: Icons.nights_stay,
      imagePath: 'assets/images/logo_icon.png',
      title: 'Paper trading',
      message:
          'Buy and sell with a virtual wallet at live prices. Coming soon.',
    );
  }
}
