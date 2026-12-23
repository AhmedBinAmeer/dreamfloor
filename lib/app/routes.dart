import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../views/widgets/dream_background.dart';
import 'design_tokens.dart';

import '../engine/optimiser.dart';
import '../models/backtest_result.dart';
import '../models/lesson.dart';
import '../models/strategy_config.dart';
import '../viewmodels/replay_view_model.dart';
import '../views/screens/progress_screen.dart';
import '../views/screens/leaderboard_screen.dart';
import '../views/screens/scan_screen.dart';
import '../views/screens/quiz_screen.dart';
import '../views/screens/replay_screen.dart';
import '../viewmodels/live_price_view_model.dart';
import '../viewmodels/auth_view_model.dart';
import '../viewmodels/coin_search_view_model.dart';
import '../viewmodels/optimiser_view_model.dart';
import '../viewmodels/price_detail_view_model.dart';
import '../viewmodels/profile_view_model.dart';
import '../views/screens/article_screen.dart';
import '../views/screens/backtest_results_screen.dart';
import '../views/screens/coin_search_screen.dart';
import '../views/screens/home_screen.dart';
import '../views/screens/kick_screen.dart';
import '../views/screens/login_screen.dart';
import '../views/screens/onboarding_screen.dart';
import '../views/screens/optimiser_screen.dart';
import '../views/screens/price_detail_screen.dart';
import '../views/screens/profile_screen.dart';
import '../views/screens/register_screen.dart';
import '../views/screens/settings_screen.dart';
import '../views/screens/splash_screen.dart';
import '../views/screens/strategy_form_screen.dart';
import '../views/screens/totem_screen.dart';
import '../views/screens/walkthrough_screen.dart';
import 'route_guard.dart';

/// Every named route in the app. Screens call
/// Navigator.pushNamed(context, AppRoutes.totem) instead of building pages.
class AppRoutes {
  static const splash = '/';
  static const home = '/home';
  static const onboarding = '/onboarding';
  static const login = '/login';
  static const article = '/article'; // argument: the Lesson
  static const register = '/register';
  static const totem = '/totem';
  static const walkthrough = '/walkthrough';
  static const kick = '/kick';
  static const settings = '/settings';
  static const profile = '/profile';
  static const priceDetail = '/price'; // argument: the symbol (String)
  static const strategy = '/strategy'; // argument: StrategyConfig to edit
  static const results = '/results'; // argument: BacktestResult
  static const search = '/search';
  static const progress = '/progress';
  static const leaderboard = '/leaderboard';
  static const scan = '/scan'; // returns the text of a scanned QR code
  static const replay = '/replay';
  static const quiz = '/quiz'; // argument: the Lesson
  // argument: (request: OptimiserRequest, strategy: StrategyConfig)
  static const optimiser = '/optimiser';

  /// Routes that hand a result back need their result type named.
  static Route<dynamic>? onGenerateRoute(RouteSettings settings) {
    if (settings.name != scan) return null;
    return MaterialPageRoute<String>(
      settings: settings,
      builder: (context) =>
          const DreamBackground(child: RouteGuard(child: ScanScreen())),
    );
  }

  // Maps each route name to the function that builds its screen, with the
  // animated background behind it. The splash paints its own.
  static Map<String, WidgetBuilder> get routes => {
    for (final MapEntry(key: name, value: build) in _screens.entries)
      name: name == splash
          ? build
          : (context) => DreamBackground(child: Builder(builder: build)),
  };

  /// Fade-through: the old screen fades out, then the new one fades and grows
  /// in. With reduce motion it is a plain fade.
  static Route<void> fadeThrough(BuildContext context, String name) {
    final still = MediaQuery.disableAnimationsOf(context);
    final cover = Theme.of(context).colorScheme.surface;
    final screen = routes[name]!;
    return PageRouteBuilder<void>(
      settings: RouteSettings(name: name),
      transitionDuration: Timing.normal,
      pageBuilder: (context, _, _) => screen(context),
      transitionsBuilder: (context, animation, _, child) {
        if (still) return FadeTransition(opacity: animation, child: child);
        final enter = CurvedAnimation(
          parent: animation,
          curve: const Interval(0.35, 1, curve: AppCurves.enter),
        );
        return Stack(
          fit: StackFit.expand,
          children: [
            // Hides the old screen during the first third. It goes away once
            // the new screen covers everything.
            if (!animation.isCompleted)
              FadeTransition(
                opacity: CurvedAnimation(
                  parent: animation,
                  curve: const Interval(0, 0.35),
                ),
                child: ColoredBox(color: cover),
              ),
            FadeTransition(
              opacity: enter,
              child: ScaleTransition(
                scale: Tween(begin: 0.92, end: 1.0).animate(enter),
                child: child,
              ),
            ),
          ],
        );
      },
    );
  }

  static Map<String, WidgetBuilder> get _screens => {
    splash: (context) => const SplashScreen(),
    home: (context) => const RouteGuard(child: HomeScreen()),
    // No guard: it is shown before anyone has logged in.
    onboarding: (context) => const OnboardingScreen(),
    article: (context) => RouteGuard(
      child: ArticleScreen(
        lesson: ModalRoute.of(context)!.settings.arguments as Lesson,
      ),
    ),
    login: (context) => const GuestGuard(child: LoginScreen()),
    register: (context) => const GuestGuard(child: RegisterScreen()),
    totem: (context) => const RouteGuard(child: TotemScreen()),
    walkthrough: (context) => const RouteGuard(child: WalkthroughScreen()),
    kick: (context) => const RouteGuard(child: KickScreen()),
    settings: (context) => const RouteGuard(child: SettingsScreen()),
    profile: (context) => RouteGuard(
      // Built inside a Builder, so that the guard has already checked there
      // is a user before the ViewModel asks for one.
      child: Builder(
        builder: (context) => ChangeNotifierProvider(
          create: (context) => ProfileViewModel(
            context.read(),
            context.read(),
            context.read<AuthViewModel>().user?.uid ?? '',
          )..load(),
          child: const ProfileScreen(),
        ),
      ),
    ),
    // No argument means a new strategy.
    strategy: (context) => RouteGuard(
      child: StrategyFormScreen(
        existing: ModalRoute.of(context)!.settings.arguments as StrategyConfig?,
      ),
    ),
    results: (context) => RouteGuard(
      child: BacktestResultsScreen(
        result: ModalRoute.of(context)!.settings.arguments as BacktestResult,
      ),
    ),
    optimiser: (context) {
      final (:request, :strategy) =
          ModalRoute.of(context)!.settings.arguments
              as ({OptimiserRequest request, StrategyConfig strategy});
      return RouteGuard(
        child: ChangeNotifierProvider(
          create: (context) => OptimiserViewModel(
            request,
            runner: context.read<OptimiserRunner>(),
          )..start(),
          child: OptimiserScreen(strategy: strategy),
        ),
      );
    },
    progress: (context) => const RouteGuard(child: ProgressScreen()),
    leaderboard: (context) => const RouteGuard(child: LeaderboardScreen()),
    quiz: (context) => RouteGuard(
      child: QuizScreen(
        lesson: ModalRoute.of(context)!.settings.arguments as Lesson,
      ),
    ),
    // A new ViewModel each visit; provider disposes it (and its timer).
    replay: (context) => RouteGuard(
      child: ChangeNotifierProvider(
        create: (context) => ReplayViewModel(context.read()),
        child: const ReplayScreen(),
      ),
    ),
    search: (context) => RouteGuard(
      child: ChangeNotifierProvider(
        create: (context) => CoinSearchViewModel(context.read())..load(),
        child: const CoinSearchScreen(),
      ),
    ),
    priceDetail: (context) {
      // Read the argument that was passed to pushNamed.
      final symbol = ModalRoute.of(context)!.settings.arguments as String;
      // A new ViewModel each time; provider disposes it when we go back.
      return RouteGuard(
        child: ChangeNotifierProvider(
          create: (context) => PriceDetailViewModel(
            context.read(),
            symbol,
            live: context.read<LivePriceViewModel>(),
          )..load(),
          child: const PriceDetailScreen(),
        ),
      );
    },
  };
}
