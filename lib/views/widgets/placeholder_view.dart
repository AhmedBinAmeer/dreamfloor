import 'package:flutter/material.dart';

/// Temporary content for screens that are built in a later milestone.
class PlaceholderView extends StatelessWidget {
  const PlaceholderView({
    super.key,
    required this.icon,
    required this.title,
    required this.message,
    this.imagePath,
  });

  final IconData icon;
  final String title;
  final String message;
  final String? imagePath; // optional asset image, shown instead of the icon

  @override
  Widget build(BuildContext context) {
    // Text styles and colours come from the app theme.
    final theme = Theme.of(context);

    return Center(
      // Scrolls instead of overflowing on a small landscape screen.
      child: SingleChildScrollView(
        padding: const EdgeInsets.all(32),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (imagePath == null)
              Icon(icon, size: 64, color: theme.colorScheme.primary)
            else
              Image.asset(imagePath!, height: 120),
            const SizedBox(height: 16),
            Text(title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 8),
            Text(
              message,
              textAlign: TextAlign.center,
              style: TextStyle(color: theme.colorScheme.onSurfaceVariant),
            ),
          ],
        ),
      ),
    );
  }
}
