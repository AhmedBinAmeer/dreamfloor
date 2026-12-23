import 'package:flutter/material.dart';

import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../viewmodels/auth_view_model.dart';
import 'glass.dart';

/// Asks first, then logs out. Used by the Drawer and by Settings.
Future<void> confirmLogout(NavigatorState navigator, AuthViewModel auth) async {
  final confirmed = await showDialog<bool>(
    context: navigator.context,
    builder: (context) => GlassDialog(
      title: context.tr('Log out?'),
      content: Text(context.tr('Log in again to get back to your portfolio.')),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Stay')),
        ),
        // Coral: this ends the session.
        FilledButton(
          style: FilledButton.styleFrom(
            backgroundColor: context.colors.error,
            foregroundColor: context.colors.onError,
          ),
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.tr('Log out')),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  // Back to the first screen; its route guard then shows the login.
  navigator.popUntil((route) => route.isFirst);
  await auth.signOut();
}
