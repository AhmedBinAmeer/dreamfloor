import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import '../views/screens/login_screen.dart';

/// Wraps a protected screen: it is only built for a signed-in user.
/// watch() rebuilds the guard when that changes, so logging in or out swaps
/// the screen without any navigation code.
class RouteGuard extends StatelessWidget {
  const RouteGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    if (auth.isSignedIn) return child;
    if (auth.isStarting) {
      return const Scaffold(body: Center(child: CircularProgressIndicator()));
    }
    return const LoginScreen();
  }
}
