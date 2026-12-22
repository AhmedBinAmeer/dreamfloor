import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../models/trading_stats.dart';
import '../../viewmodels/leaderboard_view_model.dart';
import '../../viewmodels/architect_view_model.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/lock_view_model.dart';
import '../../viewmodels/profile_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/formatters.dart';

/// Who you are, your trading numbers, and the account's security settings.
class ProfileScreen extends StatelessWidget {
  const ProfileScreen({super.key});

  static const _months = [
    'January', 'February', 'March', 'April', 'May', 'June', //
    'July', 'August', 'September', 'October', 'November', 'December',
  ];

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final profile = context.watch<ProfileViewModel>();
    final lock = context.watch<LockViewModel>();
    final stats = TradingStats.from(context.watch<TradingViewModel>().history);
    final strategies = context.watch<ArchitectViewModel>().strategies.length;
    if (user == null) return const Scaffold(); // just logged out

    final since = user.createdAt;
    final avatar = profile.avatar;
    return Scaffold(
      appBar: AppBar(title: const Text('Profile')),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Semantics(
              label: 'Change profile picture',
              button: true,
              child: InkWell(
                customBorder: const CircleBorder(),
                onTap: profile.isBusy ? null : () => _chooseAvatar(context),
                child: CircleAvatar(
                  radius: 48,
                  backgroundImage: avatar == null ? null : MemoryImage(avatar),
                  child: avatar == null
                      ? const Icon(Icons.add_a_photo, size: 32)
                      : null,
                ),
              ),
            ),
          ),
          if (profile.isBusy) const LinearProgressIndicator(),
          ListTile(
            title: Text(
              profile.username.isEmpty ? 'Choose a username' : profile.username,
            ),
            subtitle: Text(
              [
                if (user.name.isNotEmpty) user.name,
                user.email,
                if (since != null)
                  'Member since ${since.day} ${_months[since.month - 1]} '
                      '${since.year}',
              ].join('\n'),
            ),
            trailing: IconButton(
              tooltip: 'Edit username',
              icon: const Icon(Icons.edit),
              onPressed: () => _editUsername(context),
            ),
          ),
          Card(
            child: Column(
              children: [
                const ListTile(
                  title: Text('Trading stats'),
                  subtitle: Text('Trades made on this phone'),
                ),
                _stat('Trades', '${stats.trades}'),
                _stat('Buys / sells', '${stats.buys} / ${stats.sells}'),
                _stat('Volume', '${formatPrice(stats.volume)} USDT'),
                _stat('Most traded', stats.favouriteSymbol ?? '-'),
                _stat('Saved strategies', '$strategies'),
              ],
            ),
          ),
          SwitchListTile(
            title: const Text('App lock'),
            subtitle: const Text('Ask for a PIN after 30 seconds away'),
            value: lock.isEnabled,
            onChanged: (on) => on ? _setPin(context) : lock.turnOff(),
          ),
          if (lock.isEnabled) ...[
            SwitchListTile(
              title: const Text('Unlock with fingerprint'),
              value: lock.usesBiometrics,
              onChanged: (on) => _setBiometrics(context, on),
            ),
            ListTile(
              leading: const Icon(Icons.pin),
              title: const Text('Change PIN'),
              onTap: () => _setPin(context),
            ),
          ],
          // Google-only accounts have no password of ours to change.
          if (user.hasPassword)
            ListTile(
              leading: const Icon(Icons.password),
              title: const Text('Change password'),
              onTap: () => _changePassword(context),
            ),
          ListTile(
            leading: Icon(
              Icons.delete_forever,
              color: Theme.of(context).colorScheme.error,
            ),
            title: const Text('Delete account'),
            onTap: () => _deleteAccount(context, user.hasPassword),
          ),
        ],
      ),
    );
  }

  // A plain Row: a ListTile cannot fit a long value at large font sizes.
  Widget _stat(String label, String value) => MergeSemantics(
    child: Padding(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
      child: Row(
        children: [
          Expanded(child: Text(label)), // wraps if it must
          const SizedBox(width: 12),
          Flexible(
            child: FittedBox(
              fit: BoxFit.scaleDown,
              alignment: Alignment.centerRight,
              child: Text(value),
            ),
          ),
        ],
      ),
    ),
  );

  void _say(ScaffoldMessengerState messenger, String text) =>
      messenger.showSnackBar(SnackBar(content: Text(text)));

  Future<void> _chooseAvatar(BuildContext context) async {
    final profile = context.read<ProfileViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final fromCamera = await showModalBottomSheet<bool>(
      context: context,
      builder: (context) => SafeArea(
        child: Wrap(
          children: [
            ListTile(
              leading: const Icon(Icons.photo_camera),
              title: const Text('Take a photo'),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: const Text('Choose from gallery'),
              onTap: () => Navigator.pop(context, false),
            ),
          ],
        ),
      ),
    );
    if (fromCamera == null) return;
    final problem = await profile.changeAvatar(fromCamera: fromCamera);
    if (problem != null) _say(messenger, problem);
  }

  Future<void> _editUsername(BuildContext context) async {
    final profile = context.read<ProfileViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final values = await FormDialog.show(
      context,
      FormDialog(
        title: 'Username',
        action: 'Save',
        fields: [DialogField.username(profile.username)],
      ),
    );
    if (values == null) return;
    final problem = await profile.saveUsername(values.first);
    _say(messenger, problem ?? 'Username saved');
  }

  Future<void> _setPin(BuildContext context) async {
    final lock = context.read<LockViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final values = await FormDialog.show(
      context,
      FormDialog(
        title: 'App PIN',
        message: 'If you forget it, you can log in with your account again.',
        action: 'Save PIN',
        fields: DialogField.newPin(),
      ),
    );
    if (values == null) return;
    await lock.setPin(values.first);
    _say(messenger, 'App lock is on');
  }

  Future<void> _setBiometrics(BuildContext context, bool on) async {
    final lock = context.read<LockViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    if (on && !await lock.canUseBiometrics()) {
      _say(messenger, 'Set up a fingerprint in the phone settings first');
      return;
    }
    await lock.setBiometrics(on);
  }

  Future<void> _changePassword(BuildContext context) async {
    final auth = context.read<AuthViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final values = await FormDialog.show(
      context,
      FormDialog(
        title: 'Change password',
        action: 'Change',
        fields: DialogField.newPassword(),
      ),
    );
    if (values == null) return;
    final problem = await auth.changePassword(values[0], values[1]);
    _say(messenger, problem ?? 'Password changed');
  }

  Future<void> _deleteAccount(BuildContext context, bool hasPassword) async {
    // Read these first: deleting the account removes this screen.
    final auth = context.read<AuthViewModel>();
    final lock = context.read<LockViewModel>();
    final profile = context.read<ProfileViewModel>();
    final leaderboard = context.read<LeaderboardViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final uid = auth.user!.uid;

    final values = await FormDialog.show(
      context,
      FormDialog(
        title: 'Delete account?',
        message:
            'Your login, cloud data and the wallet, trades, strategies and '
            'alerts on this phone are removed. This cannot be undone.'
            '${hasPassword ? '' : '\nGoogle will ask you to sign in again.'}',
        action: 'Delete forever',
        fields: [
          if (hasPassword)
            DialogField(
              'Your password',
              (v, _) => v.isEmpty ? 'Enter your password' : null,
              hidden: true,
            ),
        ],
      ),
    );
    if (values == null) return;
    // Or a price tick could put the line back while the account is deleted.
    leaderboard.isSuspended = true;
    final problem = await auth.deleteAccount(hasPassword ? values.first : null);
    leaderboard.isSuspended = false;
    if (problem != null) {
      _say(messenger, problem);
      return;
    }
    await lock.forget(uid);
    await profile.deleteAvatarFile();
    navigator.popUntil((route) => route.isFirst);
    _say(messenger, 'Your account was deleted');
  }
}
