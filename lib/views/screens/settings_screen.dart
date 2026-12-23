import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../services/crash_service.dart';
import '../../viewmodels/leaderboard_view_model.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../widgets/formatters.dart';
import '../widgets/logout_dialog.dart';
import '../widgets/pkr_rate_tile.dart';
import '../widgets/glass.dart';

/// App settings. Opened from the Drawer.
class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  static const _languages = {'en': 'English', 'ur': 'اردو'};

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
        title: Text(context.tr('Reset wallet?')),
        content: Text(
          context.tr(
            'Your balance goes back to 100,000 USDT. All positions, orders and trade history are deleted. This cannot be undone.',
          ),
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Reset')),
          ),
        ],
      ),
    );
    if (confirmed != true || !context.mounted) return;
    final done = context.tr('Wallet reset to {0} USDT', ['{0}']);
    await leaderboard.restartWeek(trading.resetWallet);
    messenger.showSnackBar(
      SnackBar(
        content: Text(fill(done, [formatMoney(trading.wallet.balance)])),
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final settings = context.watch<SettingsViewModel>();
    final leaderboard = context.watch<LeaderboardViewModel>();

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Settings'))),
      body: ListView(
        padding: const EdgeInsets.all(8),
        children: [
          if (user != null)
            Card(
              child: ListTile(
                leading: const Icon(Icons.account_circle),
                title: Text(
                  user.name.isEmpty ? context.tr('Signed in') : user.name,
                ),
                subtitle: Text(context.ltr(user.email)),
                trailing: TextButton(
                  onPressed: () => confirmLogout(
                    Navigator.of(context),
                    context.read<AuthViewModel>(),
                  ),
                  child: Text(context.tr('Log out')),
                ),
              ),
            ),
          GlassSection(
            title: context.tr('Appearance'),
            children: [
              ListTile(
                title: Text(context.tr('Theme')),
                subtitle: Text(context.tr(_themeNames[settings.themeMode]!)),
                trailing: PopupMenuButton<ThemeMode>(
                  tooltip: context.tr('Choose theme'),
                  icon: const Icon(Icons.palette),
                  initialValue: settings.themeMode,
                  onSelected: settings.setThemeMode,
                  itemBuilder: (context) => [
                    for (final entry in _themeNames.entries)
                      PopupMenuItem(
                        value: entry.key,
                        child: Text(context.tr(entry.value)),
                      ),
                  ],
                ),
              ),
              ListTile(
                title: Text(context.tr('Language')),
                // Each language is named in itself, so it can always be found.
                subtitle: Text(_languages[settings.locale.languageCode]!),
                trailing: PopupMenuButton<String>(
                  tooltip: context.tr('Choose language'),
                  icon: const Icon(Icons.language),
                  initialValue: settings.locale.languageCode,
                  onSelected: settings.setLanguage,
                  itemBuilder: (context) => [
                    for (final entry in _languages.entries)
                      PopupMenuItem(value: entry.key, child: Text(entry.value)),
                  ],
                ),
              ),
            ],
          ),
          GlassSection(
            title: context.tr('Notifications'),
            children: [
              Padding(
                padding: const EdgeInsets.all(16),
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
                    constraints: const BoxConstraints(
                      minHeight: 44,
                      minWidth: 110,
                    ),
                    children: [
                      Text(context.tr('Price alerts')),
                      Text(context.tr('Order fills')),
                    ],
                  ),
                ),
              ),
            ],
          ),
          GlassSection(
            title: context.tr('Trading'),
            children: [
              SwitchListTile(
                title: Text(context.tr('Shake to refresh')),
                subtitle: Text(context.tr('Shake the phone on The Dream tab')),
                value: settings.shakeToRefresh,
                onChanged: settings.setShakeToRefresh,
              ),
              SwitchListTile(
                title: Text(context.tr('Show values in rupees')),
                subtitle: Text(
                  context.tr('Adds a PKR estimate under your balance'),
                ),
                value: settings.showPkr,
                onChanged: settings.setShowPkr,
              ),
              if (settings.showPkr) const PkrRateTile(),
              SwitchListTile(
                title: Text(context.tr('Weekly leaderboard')),
                subtitle: Text(
                  leaderboard.error ??
                      context.tr(
                        'Show your username and weekly return to other users',
                      ),
                ),
                value: leaderboard.isJoined,
                onChanged: leaderboard.isBusy
                    ? null
                    : (on) => on ? leaderboard.join() : leaderboard.leave(),
              ),
            ],
          ),
          GlassSection(
            title: context.tr('Data'),
            children: [
              if (kDebugMode)
                ListTile(
                  leading: const Icon(Icons.bug_report_outlined),
                  title: Text(context.tr('Send a test crash report')),
                  onTap: CrashService.sendTestReport,
                ),
              ListTile(
                title: Text(context.tr('Reset wallet')),
                subtitle: Text(
                  context.tr('Start again with 100,000 virtual USDT'),
                ),
                trailing: IconButton(
                  tooltip: context.tr('Reset wallet'),
                  icon: const Icon(Icons.restart_alt),
                  color: Theme.of(context).colorScheme.error,
                  onPressed: () => _resetWallet(context),
                ),
              ),
            ],
          ),
          const SizedBox(height: 16),
        ],
      ),
    );
  }
}
