import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../widgets/candle_loader.dart';
import '../../l10n/translations.dart';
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
      appBar: AppBar(title: Text(context.tr('Profile'))),
      body: ListView(
        padding: const EdgeInsets.all(16),
        children: [
          Center(
            child: Semantics(
              label: context.tr('Change profile picture'),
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
          if (profile.isBusy) const Center(child: CandleLoader.medium()),
          ListTile(
            title: Text(
              profile.username.isEmpty
                  ? context.tr('Choose a username')
                  : profile.username,
            ),
            subtitle: Text(
              [
                if (user.name.isNotEmpty) user.name,
                context.ltr(user.email),
                if (since != null)
                  context.tr('Member since {0}', [
                    // intl writes the month in the app's language.
                    DateFormat.yMMMMd(
                      Localizations.localeOf(context).languageCode,
                    ).format(since),
                  ]),
              ].join('\n'),
            ),
            trailing: IconButton(
              tooltip: context.tr('Edit username'),
              icon: const Icon(Icons.edit),
              onPressed: () => _editUsername(context),
            ),
          ),
          Card(
            child: Column(
              children: [
                ListTile(
                  title: Text(context.tr('Trading stats')),
                  subtitle: Text(context.tr('Trades made on this phone')),
                ),
                _stat(context, context.tr('Trades'), '${stats.trades}'),
                _stat(
                  context,
                  context.tr('Buys / sells'),
                  '${stats.buys} / ${stats.sells}',
                ),
                _stat(
                  context,
                  context.tr('Volume'),
                  '${formatPrice(stats.volume)} USDT',
                ),
                _stat(
                  context,
                  context.tr('Most traded'),
                  stats.favouriteSymbol ?? '-',
                ),
                _stat(context, context.tr('Saved strategies'), '$strategies'),
              ],
            ),
          ),
          SwitchListTile(
            title: Text(context.tr('App lock')),
            subtitle: Text(context.tr('Ask for a PIN after 30 seconds away')),
            value: lock.isEnabled,
            onChanged: (on) => on ? _setPin(context) : lock.turnOff(),
          ),
          if (lock.isEnabled) ...[
            SwitchListTile(
              title: Text(context.tr('Unlock with fingerprint')),
              value: lock.usesBiometrics,
              onChanged: (on) => _setBiometrics(context, on),
            ),
            ListTile(
              leading: const Icon(Icons.pin),
              title: Text(context.tr('Change PIN')),
              onTap: () => _setPin(context),
            ),
          ],
          // Google-only accounts have no password of ours to change.
          if (user.hasPassword)
            ListTile(
              leading: const Icon(Icons.password),
              title: Text(context.tr('Change password')),
              onTap: () => _changePassword(context),
            ),
          ListTile(
            leading: Icon(
              Icons.delete_forever,
              color: Theme.of(context).colorScheme.error,
            ),
            title: Text(context.tr('Delete account')),
            onTap: () => _deleteAccount(context, user.hasPassword),
          ),
        ],
      ),
    );
  }

  // A plain Row: a ListTile cannot fit a long value at large font sizes.
  Widget _stat(BuildContext context, String label, String value) =>
      MergeSemantics(
        child: Padding(
          padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
          child: Row(
            children: [
              Expanded(child: Text(label)), // wraps if it must
              const SizedBox(width: 12),
              Flexible(
                child: FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerEnd,
                  child: Text(context.ltr(value)),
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
              title: Text(context.tr('Take a photo')),
              onTap: () => Navigator.pop(context, true),
            ),
            ListTile(
              leading: const Icon(Icons.photo_library),
              title: Text(context.tr('Choose from gallery')),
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
        title: context.tr('Username'),
        action: context.tr('Save'),
        fields: [DialogField.username(context, profile.username)],
      ),
    );
    if (values == null) return;
    if (!context.mounted) return;
    final saved = context.tr('Username saved');
    final problem = await profile.saveUsername(values.first);
    _say(messenger, problem ?? saved);
  }

  Future<void> _setPin(BuildContext context) async {
    final lock = context.read<LockViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final values = await FormDialog.show(
      context,
      FormDialog(
        title: context.tr('App PIN'),
        message: context.tr(
          'If you forget it, you can log in with your account again.',
        ),
        action: context.tr('Save PIN'),
        fields: DialogField.newPin(context),
      ),
    );
    if (values == null) return;
    if (!context.mounted) return;
    final isOn = context.tr('App lock is on');
    await lock.setPin(values.first);
    _say(messenger, isOn);
  }

  Future<void> _setBiometrics(BuildContext context, bool on) async {
    final lock = context.read<LockViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final needsSetUp = context.tr(
      'Set up a fingerprint in the phone settings first',
    );
    if (on && !await lock.canUseBiometrics()) {
      _say(messenger, needsSetUp);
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
        title: context.tr('Change password'),
        action: context.tr('Change'),
        fields: DialogField.newPassword(context),
      ),
    );
    if (values == null) return;
    if (!context.mounted) return;
    final changed = context.tr('Password changed');
    final problem = await auth.changePassword(values[0], values[1]);
    _say(messenger, problem ?? changed);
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
        title: context.tr('Delete account?'),
        message: [
          context.tr(
            'Your login, cloud data and the wallet, trades, strategies and '
            'alerts on this phone are removed. This cannot be undone.',
          ),
          if (!hasPassword) context.tr('Google will ask you to sign in again.'),
        ].join('\n'),
        action: context.tr('Delete forever'),
        fields: [
          if (hasPassword)
            DialogField(
              context.tr('Your password'),
              (v, _) => v.isEmpty ? context.tr('Enter your password') : null,
              hidden: true,
            ),
        ],
      ),
    );
    if (values == null || !context.mounted) return;
    final deleted = context.tr('Your account was deleted');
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
    _say(messenger, deleted);
  }
}
