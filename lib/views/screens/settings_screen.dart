import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_view_model.dart';
import '../widgets/placeholder_view.dart';

/// App settings. Opened from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  Future<void> _signOut(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final navigator = Navigator.of(context);
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Sign out?'),
        content: const Text('Log in again to get back to your portfolio.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Stay'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Sign out'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    // Close Settings first; the guarded home route then shows the login.
    navigator.popUntil((route) => route.isFirst);
    await auth.signOut();
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    return Scaffold(
      // AppBar adds a back button automatically for a pushed route.
      appBar: AppBar(title: const Text('Settings')),
      body: Column(
        children: [
          if (user != null)
            Card(
              margin: const EdgeInsets.all(16),
              child: ListTile(
                leading: const Icon(Icons.account_circle),
                title: Text(user.name.isEmpty ? 'Signed in' : user.name),
                subtitle: Text(user.email),
                trailing: TextButton(
                  onPressed: () => _signOut(context),
                  child: const Text('Sign out'),
                ),
              ),
            ),
          const Expanded(
            child: PlaceholderView(
              icon: Icons.settings,
              title: 'Preferences',
              message: 'Theme and wallet options. Coming soon.',
            ),
          ),
        ],
      ),
    );
  }
}
