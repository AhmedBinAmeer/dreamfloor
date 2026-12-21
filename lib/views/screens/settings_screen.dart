import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_view_model.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/placeholder_view.dart';

/// App settings. Opened from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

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
                  onPressed: () => confirmLogout(
                    Navigator.of(context),
                    context.read<AuthViewModel>(),
                  ),
                  child: const Text('Log out'),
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
