import 'package:flutter/material.dart';
import 'package:intl/intl.dart' show DateFormat;
import 'package:provider/provider.dart';

import '../../app/app_info.dart';
import '../../app/design_tokens.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../models/portfolio_summary.dart';
import '../../models/progress.dart';
import '../../viewmodels/alert_view_model.dart';
import '../../viewmodels/auth_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/profile_view_model.dart';
import '../../viewmodels/progress_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../../viewmodels/watchlist_view_model.dart';
import 'animated_number.dart';
import 'formatters.dart';
import 'glass.dart';
import 'logout_dialog.dart';
import 'xp_ring.dart';

/// One row of the menu.
class _Entry {
  const _Entry(
    this.icon,
    this.title,
    this.subtitle,
    this.tint, {
    this.route,
    this.action,
    this.count = 0,
  });

  final IconData icon;
  final String title; // English; translated when shown
  final String subtitle;
  final Color tint;
  final String? route; // a screen to open, or else
  final VoidCallback? action; // something to do
  final int count; // a small number badge, hidden when 0
}

/// The side menu: a glass panel with the user's level and portfolio at the
/// top and the screens that are not in the bottom bar, in groups.
class AppDrawer extends StatefulWidget {
  const AppDrawer({super.key, required this.onOpenTab, required this.onScan});

  final ValueChanged<int> onOpenTab; // to reach a bottom-bar tab
  final VoidCallback onScan; // scan a strategy QR code

  @override
  State<AppDrawer> createState() => _AppDrawerState();
}

// The Drawer is built each time it opens, so the entrance plays each time.
class _AppDrawerState extends State<AppDrawer>
    with SingleTickerProviderStateMixin {
  late final AnimationController _entrance = AnimationController(
    vsync: this,
    duration: Timing.slow,
  );
  String? _tapped; // lit up while the menu closes

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    if (MediaQuery.disableAnimationsOf(context)) {
      _entrance.value = 1;
    } else if (_entrance.isDismissed) {
      _entrance.forward();
    }
  }

  @override
  void dispose() {
    _entrance.dispose();
    super.dispose();
  }

  void _open(_Entry entry) {
    setState(() => _tapped = entry.title);
    Navigator.pop(context); // close the drawer first
    if (entry.route != null) {
      Navigator.pushNamed(context, entry.route!); // then open the screen
    } else {
      entry.action?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<AlertViewModel>().alerts;
    final challengeWaiting = !context.watch<ProgressViewModel>().challengeDone;
    final colors = context.colors;
    final sections = <String, List<_Entry>>{
      'Account': [
        _Entry(
          Icons.person,
          'Profile',
          'Username, picture and stats',
          colors.primary,
          route: AppRoutes.profile,
        ),
        _Entry(
          Icons.emoji_events,
          'Progress',
          'XP, level, badges and daily challenge',
          colors.secondary,
          route: AppRoutes.progress,
          count: challengeWaiting ? 1 : 0, // today's challenge is waiting
        ),
      ],
      'Learn': [
        _Entry(
          Icons.school,
          'Totem',
          'Lessons and quizzes',
          colors.primary,
          route: AppRoutes.totem,
        ),
        _Entry(
          Icons.history,
          'Replay mode',
          'Replay a past day',
          colors.secondary,
          route: AppRoutes.replay,
        ),
      ],
      'Tools': [
        _Entry(
          Icons.notifications,
          'The Kick',
          'Price alerts',
          colors.error,
          route: AppRoutes.kick,
          count: alerts.where((a) => a.isActive).length,
        ),
        _Entry(
          Icons.tune,
          'Optimiser',
          'Tune a strategy in Deeper Level',
          colors.secondary,
          action: () => widget.onOpenTab(1), // it starts from Deeper Level
        ),
        _Entry(
          Icons.qr_code_scanner,
          'Scan strategy QR',
          'Import a shared strategy',
          colors.primary,
          action: widget.onScan,
        ),
      ],
      'Community': [
        _Entry(
          Icons.leaderboard,
          'Leaderboard',
          'Weekly return of other traders',
          colors.secondary,
          route: AppRoutes.leaderboard,
        ),
      ],
      'App': [
        _Entry(
          Icons.settings,
          'Settings',
          'Theme, language and alerts',
          colors.onSurfaceVariant,
          route: AppRoutes.settings,
        ),
      ],
    };

    // Each part of the menu gets its own step in the entrance.
    final rows = <Widget>[
      const _Header(),
      for (final MapEntry(key: caption, value: entries)
          in sections.entries) ...[
        _Caption(context.tr(caption)),
        for (final entry in entries)
          _Item(
            entry: entry,
            selected: _tapped == entry.title,
            onTap: () => _open(entry),
          ),
      ],
    ];

    // Rounded on the side that faces the app (the left side in Urdu).
    final radius = const BorderRadiusDirectional.horizontal(
      end: Radius.circular(Radii.lg),
    ).resolve(Directionality.of(context));
    return Drawer(
      backgroundColor: Colors.transparent,
      elevation: 0,
      shape: RoundedRectangleBorder(borderRadius: radius),
      child: GlassSurface(
        strong: true,
        borderRadius: radius,
        child: SafeArea(
          child: Column(
            children: [
              Expanded(
                // Scrolls on short or landscape screens.
                child: SingleChildScrollView(
                  padding: const EdgeInsets.all(Space.md),
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      for (var i = 0; i < rows.length; i++)
                        _Entrance(
                          animation: _entrance,
                          index: i,
                          count: rows.length,
                          child: rows[i],
                        ),
                    ],
                  ),
                ),
              ),
              const _Footer(),
            ],
          ),
        ),
      ),
    );
  }
}

/// Slides a row in from the side and fades it in, a little after the row
/// above it (a stagger).
class _Entrance extends StatelessWidget {
  const _Entrance({
    required this.animation,
    required this.index,
    required this.count,
    required this.child,
  });

  final Animation<double> animation;
  final int index, count;
  final Widget child;

  @override
  Widget build(BuildContext context) {
    // Each row moves for 60% of the time; the starts are spread over the
    // other 40%, top row first.
    final start = 0.4 * index / count;
    final step = CurvedAnimation(
      parent: animation,
      curve: Interval(start, start + 0.6, curve: AppCurves.enter),
    );
    // In Urdu the menu is on the right, so the rows come from the right.
    final side = Directionality.of(context) == TextDirection.rtl ? 1.0 : -1.0;
    return FadeTransition(
      opacity: step,
      child: SlideTransition(
        position: Tween(
          begin: Offset(0.25 * side, 0),
          end: Offset.zero,
        ).animate(step),
        child: child,
      ),
    );
  }
}

/// Picture, level, name and the portfolio card.
class _Header extends StatelessWidget {
  const _Header();

  @override
  Widget build(BuildContext context) {
    final user = context.watch<AuthViewModel>().user;
    final progress = context.watch<ProgressViewModel>().progress;
    if (user == null) return const SizedBox.shrink(); // just logged out
    // A ViewModel for the menu's own lifetime: it reads the username and
    // picture when the menu opens and is disposed when it closes.
    return ChangeNotifierProvider(
      create: (context) =>
          ProfileViewModel(context.read(), context.read(), user.uid)..load(),
      child: Consumer<ProfileViewModel>(
        builder: (context, profile, _) {
          final name = profile.username.isNotEmpty
              ? profile.username
              : user.name.isNotEmpty
              ? user.name
              : context.tr('Trader');
          final since = user.createdAt;
          return Padding(
            padding: const EdgeInsets.fromLTRB(
              Space.sm,
              Space.sm,
              Space.sm,
              Space.sm,
            ),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Row(
                  children: [
                    XpAvatar(
                      name: name,
                      picture: profile.avatar,
                      level: progress.level,
                      progress: progress.xpIntoLevel / Progress.xpPerLevel,
                    ),
                    const SizedBox(width: Space.lg),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            name,
                            style: Theme.of(context).textTheme.titleLarge,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                          ),
                          Text(
                            context.tr('Level {0}', ['${progress.level}']),
                            style: TextStyle(
                              color: context.colors.secondary,
                              fontWeight: FontWeight.w500,
                            ),
                          ),
                          if (since != null)
                            Text(
                              context.tr('Member since {0}', [
                                DateFormat.yMMMd(
                                  Localizations.localeOf(context).languageCode,
                                ).format(since),
                              ]),
                              style: TextStyle(
                                color: context.colors.onSurfaceVariant,
                                fontSize: 12,
                              ),
                            ),
                        ],
                      ),
                    ),
                  ],
                ),
                const SizedBox(height: Space.lg),
                const _PortfolioCard(),
              ],
            ),
          );
        },
      ),
    );
  }
}

/// Portfolio value and how much it moved today.
class _PortfolioCard extends StatelessWidget {
  const _PortfolioCard();

  @override
  Widget build(BuildContext context) {
    final trading = context.watch<TradingViewModel>();
    final live = context.watch<LivePriceViewModel>();
    final watchlist = context.watch<WatchlistViewModel>();
    // The fetched or cached ticker, replaced by a live one when there is one.
    final tickers = {for (final t in watchlist.tickers) t.symbol: t};
    for (final position in trading.positions) {
      final ticker = live.latest(position.symbol);
      if (ticker != null) tickers[position.symbol] = ticker;
    }
    final summary = PortfolioSummary(trading.wallet, trading.positions, {
      for (final t in tickers.values) t.symbol: t.price,
    });
    final today = PortfolioSummary.dayChange(trading.positions, tickers);
    final up = today >= 0;
    final colour = up ? context.colors.primary : context.colors.error;
    final caption = TextStyle(
      color: context.colors.onSurfaceVariant,
      fontSize: 12,
    );

    return GlassTile(
      child: Row(
        children: [
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(context.tr('Portfolio value'), style: caption),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: AlignmentDirectional.centerStart,
                  child: AnimatedNumber(
                    value: summary.total,
                    format: (v) => '${formatMoney(v)} USDT',
                    style: const TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: Space.sm),
          Column(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(context.tr('Today'), style: caption),
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(
                    up ? Icons.arrow_drop_up : Icons.arrow_drop_down,
                    color: colour,
                  ),
                  Text(
                    context.ltr('${up ? '+' : '-'}${formatMoney(today.abs())}'),
                    style: TextStyle(
                      color: colour,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                ],
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// A small heading above a group of rows.
class _Caption extends StatelessWidget {
  const _Caption(this.text);

  final String text;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsetsDirectional.fromSTEB(
        Space.md,
        Space.lg,
        Space.md,
        Space.xs,
      ),
      child: Text(
        text.toUpperCase(), // Urdu has no capitals, so it is unchanged
        style: TextStyle(
          color: context.colors.onSurfaceVariant,
          fontSize: 11,
          fontWeight: FontWeight.w600,
          letterSpacing: 1.2,
        ),
      ),
    );
  }
}

/// A row: tinted icon square, title, one-line subtitle and a number badge.
class _Item extends StatelessWidget {
  const _Item({
    required this.entry,
    required this.selected,
    required this.onTap,
  });

  final _Entry entry;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    // The highlight fades in behind the row that was tapped, while the menu
    // slides away.
    return AnimatedContainer(
      duration: still ? Duration.zero : Timing.normal,
      curve: AppCurves.enter,
      margin: const EdgeInsets.symmetric(vertical: 2),
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(Radii.sm),
        color: selected
            ? entry.tint.withValues(alpha: 0.18)
            : Colors.transparent,
        border: Border.all(
          color: selected
              ? entry.tint.withValues(alpha: 0.5)
              : Colors.transparent,
        ),
      ),
      child: Material(
        type: MaterialType.transparency,
        child: ListTile(
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(Radii.sm),
          ),
          contentPadding: const EdgeInsets.symmetric(horizontal: Space.sm),
          leading: Container(
            width: 40,
            height: 40,
            decoration: BoxDecoration(
              color: entry.tint.withValues(alpha: 0.16),
              borderRadius: BorderRadius.circular(Radii.sm),
            ),
            child: Icon(entry.icon, color: entry.tint, size: 22),
          ),
          title: Text(
            context.tr(entry.title),
            style: const TextStyle(fontWeight: FontWeight.w500),
          ),
          subtitle: Text(
            context.tr(entry.subtitle),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          trailing: entry.count == 0
              ? null
              : Badge.count(
                  count: entry.count,
                  backgroundColor: entry.tint,
                  textColor: context.colors.surface,
                ),
          onTap: onTap,
        ),
      ),
    );
  }
}

/// Theme switch, version and Logout.
class _Footer extends StatelessWidget {
  const _Footer();

  @override
  Widget build(BuildContext context) {
    final settings = context.read<SettingsViewModel>();
    final dark = Theme.of(context).brightness == Brightness.dark;
    return DecoratedBox(
      decoration: BoxDecoration(
        border: Border(
          top: BorderSide(
            color: context.colors.onSurface.withValues(alpha: 0.08),
          ),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(
          horizontal: Space.sm,
          vertical: Space.xs,
        ),
        child: Row(
          children: [
            IconButton(
              tooltip: dark
                  ? context.tr('Switch to light theme')
                  : context.tr('Switch to dark theme'),
              icon: Icon(dark ? Icons.light_mode : Icons.dark_mode),
              onPressed: () => settings.setThemeMode(
                dark ? ThemeMode.light : ThemeMode.dark,
              ),
            ),
            Expanded(
              child: Text(
                context.tr('Version {0}', [appVersion]),
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ),
            TextButton.icon(
              style: TextButton.styleFrom(
                foregroundColor: context.colors.error,
              ),
              icon: const Icon(Icons.logout),
              label: Text(context.tr('Logout')),
              onPressed: () {
                // Read these first: closing the drawer removes its context.
                final navigator = Navigator.of(context);
                final auth = context.read<AuthViewModel>();
                navigator.pop(); // close the drawer
                confirmLogout(navigator, auth);
              },
            ),
          ],
        ),
      ),
    );
  }
}
