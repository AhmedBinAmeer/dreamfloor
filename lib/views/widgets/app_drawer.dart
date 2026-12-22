import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../viewmodels/auth_view_model.dart';
import 'logout_dialog.dart';
import 'wordmark.dart';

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
            child: Align(
              alignment: AlignmentDirectional.bottomStart,
              child: _Wordmark(),
            ),
          ),
          _item(
            context,
            Icons.person,
            context.tr('Profile'),
            AppRoutes.profile,
          ),
          _item(context, Icons.school, context.tr('Totem'), AppRoutes.totem),
          _item(
            context,
            Icons.emoji_events,
            context.tr('Progress'),
            AppRoutes.progress,
          ),
          _item(
            context,
            Icons.history,
            context.tr('Replay mode'),
            AppRoutes.replay,
          ),
          _item(
            context,
            Icons.leaderboard,
            context.tr('Leaderboard'),
            AppRoutes.leaderboard,
          ),
          _item(
            context,
            Icons.notifications,
            context.tr('The Kick'),
            AppRoutes.kick,
          ),
          _item(
            context,
            Icons.settings,
            context.tr('Settings'),
            AppRoutes.settings,
          ),
          const Divider(),
          ListTile(
            leading: const Icon(Icons.logout),
            title: Text(context.tr('Logout')),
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
        const Flexible(child: Wordmark()),
      ],
    );
  }
}
