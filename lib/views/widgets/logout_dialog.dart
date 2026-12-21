import 'package:flutter/material.dart';

import '../../viewmodels/auth_view_model.dart';

/// Asks first, then logs out. Used by the Drawer and by Settings.
Future<void> confirmLogout(NavigatorState navigator, AuthViewModel auth) async {
  final confirmed = await showDialog<bool>(
    context: navigator.context,
    builder: (context) => AlertDialog(
      title: const Text('Log out?'),
      content: const Text('Log in again to get back to your portfolio.'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: const Text('Stay'),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: const Text('Log out'),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  // Back to the first screen; its route guard then shows the login.
  navigator.popUntil((route) => route.isFirst);
  await auth.signOut();
}
