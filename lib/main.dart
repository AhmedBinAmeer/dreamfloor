import 'package:flutter/material.dart';

import 'app/routes.dart';
import 'app/theme.dart';

void main() {
  runApp(const DreamfloorApp());
}

/// Root widget: sets up the theme and the named routes once for the whole app.
class DreamfloorApp extends StatelessWidget {
  const DreamfloorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      title: 'Dreamfloor',
      debugShowCheckedModeBanner: false,
      theme: AppTheme.dark,
      initialRoute: AppRoutes.splash, // the first screen shown
      routes: AppRoutes.routes,
    );
  }
}
