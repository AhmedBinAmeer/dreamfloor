import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';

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
              alignment: Alignment.bottomLeft,
              child: Text(
                'Dreamfloor',
                style: TextStyle(fontSize: 24, fontWeight: FontWeight.w600),
              ),
            ),
          ),
          _item(context, Icons.school, 'Totem', AppRoutes.totem),
          _item(context, Icons.notifications, 'The Kick', AppRoutes.kick),
          _item(context, Icons.settings, 'Settings', AppRoutes.settings),
        ],
      ),
    );
  }

  // One menu row, written once and reused three times.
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
