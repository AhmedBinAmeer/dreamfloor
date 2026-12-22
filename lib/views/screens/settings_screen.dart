import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/leaderboard_view_model.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../widgets/formatters.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/pkr_rate_tile.dart';

/// App settings. Opened from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _themeNames = {
    ThemeMode.light: 'Light',
    ThemeMode.dark: 'Dark',
    ThemeMode.system: 'System Default',
  };

  /// Asks first, because a reset cannot be undone.
  Future<void> _resetWallet(BuildContext context) async {
    final trading = context.read<TradingViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final leaderboard = context.read<LeaderboardViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Reset wallet?'),
        content: const Text(
          'Your balance goes back to 100,000 USDT. All positions, orders and '
          'trade history are deleted. This cannot be undone.',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Reset'),
          ),
        ],
      ),
    );
    if (confirmed != true) return;
    await leaderboard.restartWeek(trading.resetWallet);
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          'Wallet reset to ${formatMoney(trading.wallet.balance)} USDT',
        ),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final settings = context.watch<SettingsViewModel>();
    final leaderboard = context.watch<LeaderboardViewModel>();

    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          if (user != null)
            Card(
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
          ListTile(
            title: const Text('Theme'),
            subtitle: Text(_themeNames[settings.themeMode]!),
            trailing: PopupMenuButton<ThemeMode>(
              tooltip: 'Choose theme',
              icon: const Icon(Icons.palette),
              initialValue: settings.themeMode,
              onSelected: settings.setThemeMode,
              itemBuilder: (context) => [
                for (final entry in _themeNames.entries)
                  PopupMenuItem(value: entry.key, child: Text(entry.value)),
              ],
            ),
          ),
          const ListTile(title: Text('Notifications')),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16),
            // Scrolls sideways if a very large font makes the buttons too wide.
            child: SingleChildScrollView(
              scrollDirection: Axis.horizontal,
              // Each button switches on and off by itself.
              child: ToggleButtons(
                isSelected: [settings.priceAlerts, settings.orderFills],
                onPressed: (index) => index == 0
                    ? settings.setPriceAlerts(!settings.priceAlerts)
                    : settings.setOrderFills(!settings.orderFills),
                borderRadius: BorderRadius.circular(8),
                constraints: const BoxConstraints(minHeight: 44, minWidth: 110),
                children: const [Text('Price alerts'), Text('Order fills')],
              ),
            ),
          ),
          SwitchListTile(
            title: const Text('Shake to refresh'),
            subtitle: const Text('Shake the phone on The Dream tab'),
            value: settings.shakeToRefresh,
            onChanged: settings.setShakeToRefresh,
          ),
          SwitchListTile(
            title: const Text('Show values in rupees'),
            subtitle: const Text('Adds a PKR estimate under your balance'),
            value: settings.showPkr,
            onChanged: settings.setShowPkr,
          ),
          if (settings.showPkr) const PkrRateTile(),
          SwitchListTile(
            title: const Text('Weekly leaderboard'),
            subtitle: Text(
              leaderboard.error ??
                  'Show your username and weekly return to other users',
            ),
            value: leaderboard.isJoined,
            onChanged: leaderboard.isBusy
                ? null
                : (on) => on ? leaderboard.join() : leaderboard.leave(),
          ),
          ListTile(
            title: const Text('Reset wallet'),
            subtitle: const Text('Start again with 100,000 virtual USDT'),
            trailing: IconButton(
              tooltip: 'Reset wallet',
              icon: const Icon(Icons.restart_alt),
              color: Theme.of(context).colorScheme.error,
              onPressed: () => _resetWallet(context),
            ),
          ),
        ],
      ),
    );
  }
}
