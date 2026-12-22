import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../viewmodels/auth_view_model.dart';
import '../views/screens/login_screen.dart';
import '../views/screens/verify_email_screen.dart';
import '../views/widgets/skeleton.dart';
import 'routes.dart';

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
    if (auth.needsVerification) return const VerifyEmailScreen();
    if (auth.isStarting) {
      return const Scaffold(body: SafeArea(child: DetailSkeleton()));
    }
    return const LoginScreen();
  }
}

/// The opposite guard, for Login and Register: a signed-in user skips them.
class GuestGuard extends StatelessWidget {
  const GuestGuard({super.key, required this.child});

  final Widget child;

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    // Also leave Register when the next step is verifying the email.
    if (!auth.isSignedIn && !auth.needsVerification) return child;
    // Navigating is not allowed during a build, so do it just after.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!context.mounted) return;
      final navigator = Navigator.of(context);
      if (navigator.canPop()) {
        // Remove this screen, so Back cannot return to it.
        navigator.popUntil((route) => route.isFirst);
      } else {
        navigator.pushReplacementNamed(AppRoutes.home);
      }
    });
    return const Scaffold(body: SafeArea(child: DetailSkeleton()));
  }
}
