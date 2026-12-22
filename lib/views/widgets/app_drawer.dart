import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../viewmodels/auth_view_model.dart';
import 'logout_dialog.dart';

/// Side menu for the screens that are not in the bottom bar.
class AppDrawer extends StatelessWidget {
  const AppDrawer({super.key});

  @override
  Widget build(BuildContext context) {
    return Drawer(
      // ListView lets the menu scroll on short or landscape screens.
      child: ListView(
        padding: EdgeInsets.zero,
        children: [
          const DrawerHeader(
            decoration: BoxDecoration(color: AppColors.dreamPurple),
            child: Align(alignment: Alignment.bottomLeft, child: _Wordmark()),
          ),
          _item(context, Icons.person, 'Profile', AppRoutes.profile),
          _item(context, Icons.school, 'Totem', AppRoutes.totem),
          _item(context, Icons.notifications, 'The Kick', AppRoutes.kick),
          _item(context, Icons.settings, 'Settings', AppRoutes.settings),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: const Text('Logout'),
            onTap: () {
              // Read these first: closing the drawer removes its context.
              final navigator = Navigator.of(context);
              final auth = context.read<AuthViewModel>();
              navigator.pop(); // close the drawer
              confirmLogout(navigator, auth);
            },
          ),
        ],
      ),
    );
  }

  // One menu row, written once and reused for each entry.
  Widget _item(
    BuildContext context,
    IconData icon,
    String title,
    String route,
  ) {
    return ListTile(
      leading: Icon(icon),
      title: Text(title),
      onTap: () {
        Navigator.pop(context); // close the drawer first
        Navigator.pushNamed(context, route); // then open the screen
      },
    );
  }
}

/// The logo icon beside the two-colour "Dreamfloor" name.
class _Wordmark extends StatelessWidget {
  const _Wordmark();

  @override
  Widget build(BuildContext context) {
    return Row(
      children: [
        Image.asset('assets/images/logo_icon.png', height: 48),
        const SizedBox(width: 12),
        // Flexible + scaleDown shrinks the name instead of overflowing when
        // the phone uses a large font size.
        const Flexible(
          child: FittedBox(
            fit: BoxFit.scaleDown,
            // Text.rich lets one line of text use more than one colour.
            child: Text.rich(
              TextSpan(
                text: 'Dream',
                style: TextStyle(color: AppColors.lightText),
                children: [
                  TextSpan(
                    text: 'floor',
                    style: TextStyle(color: AppColors.neonTeal),
                  ),
                ],
              ),
              style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
            ),
          ),
        ),
      ],
    );
  }
}
