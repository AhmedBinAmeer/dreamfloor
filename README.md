# Dreamfloor

**Trade in the dream. Win in reality.**

Dreamfloor is a beginner-friendly **paper trading and strategy backtesting** app for Android.
You trade live crypto prices with virtual money and test trading strategies on historical data.
No real money is ever involved. *Virtual money only. Not financial advice.*

Built as the semester project for **CS-281 Mobile Computing (Air University)** with Flutter and Dart.

## Download

**[Download the Android app (APK)](https://github.com/AhmedBinAmeer/dreamfloor/releases/latest/download/dreamfloor.apk)**
· [All releases](https://github.com/AhmedBinAmeer/dreamfloor/releases)

Android 7.0 or newer. Open the file on the phone and allow "Install unknown apps" for your browser or
file manager when Android asks. The repository is private, so the link works for people who have been
added to it. The APK is signed with the debug key: fine for coursework, not for the Play Store.

## Screenshots

| Splash | The Dream | Coin and chart |
|---|---|---|
| ![Splash](docs/screenshots/splash.png) | ![The Dream](docs/screenshots/the-dream.png) | ![Coin and chart](docs/screenshots/price-detail.png) |

| Reality Check | Menu | Progress |
|---|---|---|
| ![Reality Check](docs/screenshots/reality-check.png) | ![Menu](docs/screenshots/menu.png) | ![Progress](docs/screenshots/progress.png) |

## Features

| In-app name | What it does |
|---|---|
| **The Dream** | Watchlist with live prices (BTC, ETH, BNB, SOL, XRP). Buy and sell with a virtual wallet of 100,000 USDT, market and limit orders, 0.1% simulated fee. Long-press a coin to make it a favourite. Shake the phone to refresh. |
| **Deeper Level** | Backtest a strategy on historical candles: choose coin, timeframe, date range and starting balance. Shows an equity curve against buy-and-hold, a trade list and metrics (return, max drawdown, win rate). Share the result as text. |
| **The Architect** | Build and save strategies: SMA crossover, RSI overbought/oversold and buy-and-hold, with sliders for the parameters. |
| **The Kick** | Price alerts ("BTC goes above 90,000"). A local notification appears when the live price crosses the target. Swipe an alert away to delete it, with Undo. |
| **Totem** | A three-page introduction on first launch, a step-by-step **first-trade walkthrough**, and six short lessons (candles, market vs limit orders, backtesting, SMA, RSI, drawdown). Each lesson has a **Read more** button that opens an article in the app. |
| **Reality Check** | Total portfolio value (cash plus coins), total profit and loss, an allocation chart and the trade history. |
| **Profile** | Username, avatar from camera or gallery, member-since date, trading stats, app lock, change password and delete account. |
| **Settings** | Light, Dark or System theme, notification types, shake-to-refresh, and **Reset wallet**. |
| **Replay mode** | Relive a past date candle by candle and trade it with a separate wallet |
| **Progress** | Quizzes, XP, levels, badges and a daily challenge with a streak |
| **Home screen widget** | Shows the portfolio value without opening the app |
| **Leaderboard** | Opt-in weekly ranking by percentage return, showing usernames only |
| **QR strategies** | Show a strategy as a QR code, or scan one and save it after a preview |
| **Voice order** | Say or type "buy 500 USDT of bitcoin"; the order form opens filled in, ready to confirm |

**Trading depth:** search any USDT pair and star it to keep it on The Dream; set a stop-loss and
take-profit on a holding; note your mood and reason for each trade and review them in Reality Check;
show values in Pakistani rupees using a downloaded or typed rate.

**Backtesting depth:** SMA, EMA, RSI, MACD and Bollinger band strategies; compare up to three on one
chart; see buys, sells and indicators on the price; Sharpe ratio, profit factor and average win and
loss; an optimiser that tries many settings; export to CSV.

Each coin card has a 24-hour sparkline, turning the phone sideways on a coin shows the chart full
screen, and order fills and alerts vibrate the phone.

**Look and feel:** a slowly moving "dream" background, frosted-glass cards, menu and bottom bar, a
loading animation made from the logo's candles, an animated splash, and small animations throughout
(cards that slide in, a check mark when an order fills, a celebration on a new level). English and
Urdu (right to left), light and dark themes, and large text sizes are supported.

Also: offline-first (cached prices and candles with an "Offline" banner), prices stream only while the
app is in the foreground, and an account (email and password) whose wallet, positions, strategies and
alerts follow you to another phone.

**Account security:** email verification before first use, password reset by email, Google sign-in,
and an optional App PIN with fingerprint unlock that locks the app after 30 seconds away. "Use email
and password instead" always works as a fallback.

## How to run

You need the Flutter SDK (Dart 3.13 or newer), Android Studio with an emulator or a phone with USB debugging.
The app is made for Android only, so the project has no iOS, web or desktop folders
(`flutter create --platforms=ios .` would add one back).

```bash
flutter pub get
flutter run                    # debug build on the connected device
flutter analyze                # static checks
flutter test                   # unit and widget tests
flutter test integration_test --no-uninstall   # on a device; see the note below
flutter build apk --release    # build/app/outputs/flutter-apk/app-release.apk
```

**Integration test.** `integration_test/app_test.dart` logs in, buys and checks Reality Check with
made-up accounts and prices. Keep `--no-uninstall`: without it Flutter removes the app afterwards,
together with everything saved on the device.

**Automatic checks.** `.github/workflows/checks.yml` runs `flutter analyze` and `flutter test` on
GitHub after every push.

**Crashlytics** must be switched on once in the Firebase console (**Crashlytics** in the menu). Debug
builds have **Settings > Send a test crash report** to check that reports arrive.

**Firebase.** Login and cloud sync use Firebase Authentication and Cloud Firestore. The project's
`lib/firebase_options.dart` and `android/app/google-services.json` point at the student Firebase
project. To use your own project, follow [docs/FIREBASE_SETUP.md](docs/FIREBASE_SETUP.md).

**Google sign-in** needs the Google provider enabled in Firebase Authentication and the SHA-1 of the
signing key added to the Android app, followed by `flutterfire configure`. Another computer has a
different debug key, so its SHA-1 must be added too.

**The release APK** is signed with the debug key, which is fine for installing and submitting
coursework but not for the Play Store (that needs your own keystore).

The app icon is generated from `assets/images/logo_icon.png` with
`dart run flutter_launcher_icons` (settings in `flutter_launcher_icons.yaml`).

**Firestore rules.** Paste [firestore.rules](firestore.rules) into the Firebase console
(**Firestore Database → Rules → Publish**). Without them the leaderboard says "The cloud database
refused access".

**Demo leaderboard.** `tools/seed_leaderboard/` adds 50 demo players to this week's leaderboard (ids
starting `demo_`, no login accounts) with the Firebase Admin SDK. Put a service account key from
**Project settings → Service accounts** in that folder as `service-account.json` (it is git-ignored),
then run `npm install` and `node seed.js` there; `node seed.js --delete` removes them. Run it again
after each Monday, when a new week starts. Say in a demo that these players are made up.

## Architecture

MVVM, following the Flutter app architecture guide:

```mermaid
flowchart TD
    subgraph UI
        V["Views<br/>screens and widgets"]
        VM["ViewModels<br/>ChangeNotifier"]
    end
    subgraph Data
        R["Repositories"]
        S["Services"]
    end
    E["Engine and strategies<br/>pure Dart rules"]
    DB[("SQLite and<br/>shared_preferences")]
    FB[("Firebase Auth,<br/>Firestore, Crashlytics")]
    API[("Binance REST<br/>and WebSocket")]
    PH["Phone: camera, microphone,<br/>sensors, notifications, widget"]

    V -- "user actions" --> VM
    VM -- "state (provider)" --> V
    VM --> R
    VM --> E
    R --> S
    S --> DB
    S --> FB
    S --> API
    S --> PH
    BG["Background task<br/>WorkManager isolate"] --> VM
```

Data flows one way: a view reads state from a ViewModel with `provider` and sends user actions back to it.
SQLite is the source of truth on the phone; Firestore is a copy that is read at login and written after changes.

```
lib/
  app/            theme, named routes, route guards
  models/         Candle, Order, Position, Wallet, Alert, Lesson, PortfolioSummary ...
  strategies/     abstract Strategy and its subclasses, StrategyFactory
  adapters/       BinanceCandleAdapter
  l10n/           the Urdu text and context.tr(...)
  engine/         trading_engine, backtest_engine (pure Dart, unit tested)
  services/       ApiClient, PriceSocket, DatabaseHelper, FirebaseService, notifications, sensors
  repositories/   one per area of data
  viewmodels/     one ChangeNotifier per screen or feature
  views/          screens/ and widgets/
test/             unit and widget tests
integration_test/ one journey on a real device
docs/             Firebase set-up, screenshots and the original logo designs
tools/            the demo leaderboard seeder (not part of the app)
```

## Course topics and where to find them

| Topic | Files |
|---|---|
| **Dart OOP**: abstraction, inheritance, polymorphism | `strategies/strategy.dart` (abstract), `sma_crossover.dart`, `rsi.dart`, `buy_and_hold.dart` |
| **Encapsulation**: private fields with getters | `models/wallet.dart`, `models/order.dart`, `models/position.dart` |
| **Design patterns**: Singleton | `services/database_helper.dart`, `services/api_client.dart` |
| Factory method | `strategies/strategy_factory.dart` |
| Adapter | `adapters/binance_candle_adapter.dart` |
| **Async**: Future, async/await | `repositories/*`, `services/api_client.dart`, `viewmodels/trading_view_model.dart` (a queue that runs trades one at a time) |
| **Streams** | `services/price_socket.dart` (WebSocket), `services/shake_detector.dart` |
| Isolates | `engine/backtest_engine.dart`, `viewmodels/deeper_level_view_model.dart` (`compute`) |
| **Collections**: List, Map, Set | candles (List), positions by symbol (Map), favourites and the open-lesson panels (Set) |
| **State management**: provider | `main.dart`, every file in `viewmodels/` |
| **Navigation**: named routes, arguments, route guard | `app/routes.dart`, `app/route_guard.dart` |
| **Widgets and layout**: Scaffold, AppBar, BottomNavigationBar, Drawer, TabBar/TabBarView, ListView, GridView, Card, ListTile, DataTable, Stack, Expanded, responsive layout | `views/screens/home_screen.dart`, `widgets/app_drawer.dart`, `backtest_results_screen.dart`, `dream_screen.dart`, `reality_check_screen.dart`, `splash_screen.dart` |
| **Inputs**: Form and validation, TextField | `widgets/order_sheet.dart`, `widgets/alert_sheet.dart`, `widgets/auth_form.dart` |
| DropdownButton, Radio, Slider | `alert_sheet.dart`, `order_sheet.dart`, `strategy_form_screen.dart` |
| DatePicker | `views/screens/deeper_level_screen.dart` |
| Switch, ToggleButtons, PopupMenuButton | `views/screens/settings_screen.dart` |
| **Dialogs**: AlertDialog, SnackBar, ModalBottomSheet | `order_sheet.dart` (confirm order), `settings_screen.dart` (reset wallet), `kick_screen.dart` (undo) |
| ExpansionPanel, Stepper | `views/screens/totem_screen.dart`, `views/screens/walkthrough_screen.dart` |
| **Gestures**: tap, long-press, swipe (Dismissible), pinch and drag | `coin_card.dart`, `kick_screen.dart`, `widgets/price_chart.dart` |
| **Images**: asset and network with error fallback | `splash_screen.dart` (asset), `widgets/coin_icon.dart` (network) |
| **Charts**: fl_chart | `price_chart.dart` (candlesticks), `equity_chart.dart`, `reality_check_screen.dart` (pie) |
| **WebView** | `views/screens/article_screen.dart` |
| **SQLite**: schema, insert, fetch, update, delete (raw SQL) | `services/database_helper.dart` |
| **shared_preferences** | `repositories/settings_repository.dart` |
| **Firebase**: Auth and Firestore CRUD | `services/firebase_service.dart`, `repositories/account_repository.dart` |
| **REST API and JSON** (Binance) | `services/api_client.dart`, `models/candle.dart`, `models/ticker.dart` (`fromJson` factories) |
| **Sensors** (accelerometer) | `services/shake_detector.dart` |
| **App lifecycle**: `WidgetsBindingObserver` | `views/widgets/lifecycle_watcher.dart` |
| **Notifications** and Android 13 permission | `services/notification_service.dart`, `viewmodels/alert_view_model.dart` |
| **Connectivity** | `services/connectivity_service.dart`, `widgets/offline_banner.dart` |
| **Intents**: share | `services/share_service.dart` (`share_plus`), `widgets/share_summary.dart` |
| **Theming**: light and dark Material 3 | `app/theme.dart` |
| **Unit tests** | `test/trading_engine_test.dart`, `backtest_engine_test.dart`, `strategies_test.dart`, `binance_candle_adapter_test.dart`, `portfolio_summary_test.dart`, `theme_test.dart` (contrast), `widget_test.dart` (every screen in light theme, landscape and large font) |

### Milestone 10: account depth

| Topic | Where |
|---|---|
| **Firebase Auth**: verification, reset, Google, re-authentication, delete | `services/firebase_service.dart` |
| **Firestore** delete and merge | `deleteCloudData`, `updateProfile` |
| **App lifecycle**: lock on resume | `widgets/lifecycle_watcher.dart`, `viewmodels/lock_view_model.dart` |
| **Biometrics** and Android permission (`local_auth`) | `services/biometric_service.dart`, `AndroidManifest.xml` |
| **Hashing** with salt (`crypto`), key-value storage | `repositories/lock_repository.dart` |
| **Camera and gallery** (`image_picker`), an implicit Android intent | `services/avatar_picker.dart` |
| **Files** (`path_provider`), base64 | `repositories/profile_repository.dart` |
| **Route guard** with three states | `app/route_guard.dart` |
| **Forms and dialogs**, ModalBottomSheet, SwitchListTile | `widgets/account_dialogs.dart`, `screens/profile_screen.dart` |
| **Stack** overlay and semantics | `main.dart`, `widgets/lock_screen.dart` |
| **Collections**: Map to count trades | `models/trading_stats.dart` |
| **Unit and widget tests** | `test/lock_test.dart`, `profile_test.dart`, `account_repository_test.dart`, `widget_test.dart` |

### Milestone 11: UI polish

| Topic | Where |
|---|---|
| **Hero animation** between two routes | `widgets/coin_card.dart`, `screens/price_detail_screen.dart` |
| **Explicit animation**: `AnimationController`, ticker mixin, `Transform` | `screens/splash_screen.dart` |
| **Implicit animation**: `TweenAnimationBuilder` | `widgets/animated_number.dart` |
| **CustomPainter** and Canvas | `widgets/sparkline.dart`, `widgets/empty_state.dart` |
| Skeleton loaders (`shimmer`) | `widgets/skeleton.dart` |
| **Orientation** and `MediaQuery`, system UI mode | `screens/price_detail_screen.dart`, `widgets/landscape_chart.dart` |
| **Haptic feedback** | `services/haptics_service.dart` |
| **Accessibility**: `Semantics`, large text, "remove animations" | chart and sparkline widgets, `price_detail_screen.dart` |
| **Widget tests**: rotation, haptics, every screen at 2x text | `test/widget_test.dart` |

### Milestone 12: trading depth

| Topic | Where |
|---|---|
| **Business rules** with unit tests: stop-loss and take-profit | `engine/trading_engine.dart`, `viewmodels/trading_view_model.dart` |
| **SQLite migration**: `ALTER TABLE`, new tables, `onUpgrade` | `services/database_helper.dart` |
| **Streams**: resubscribing when the set of coins changes | `services/price_socket.dart`, `main.dart` |
| **REST + JSON**: exchangeInfo, exchange rate | `repositories/market_repository.dart`, `services/exchange_rate_service.dart` |
| **Search**: TextField filtering a `ListView.builder` | `screens/coin_search_screen.dart`, `viewmodels/coin_search_view_model.dart` |
| **ChoiceChip**, Wrap, enum, journal CRUD | `widgets/journal_section.dart`, `repositories/journal_repository.dart` |
| **Forms in bottom sheets and dialogs** | `widgets/targets_sheet.dart`, `widgets/pkr_rate_tile.dart` |
| **shared_preferences** | rupee switch and rate in `repositories/settings_repository.dart` |

### Milestone 13: backtesting depth

| Topic | Where |
|---|---|
| **Inheritance and polymorphism**: three more `Strategy` subclasses | `strategies/ema_crossover.dart`, `macd.dart`, `bollinger.dart` |
| **Method overriding**: each strategy supplies its own indicator lines | `priceLines` and `panelLines` in `strategies/strategy.dart` |
| **Factory method** | `strategies/strategy_factory.dart` |
| **Lists and Maps**: indicator maths, comparisons by name | `strategies/indicators.dart`, `engine/backtest_engine.dart` |
| **Isolates**: `Isolate.spawn`, `SendPort`, `ReceivePort`, progress as a Stream | `engine/optimiser.dart`, `viewmodels/optimiser_view_model.dart` |
| **FilterChip**, LinearProgressIndicator, four-tab TabBar, DataTable | `screens/deeper_level_screen.dart`, `optimiser_screen.dart`, `backtest_results_screen.dart` |
| **Charts and gestures**: markers, overlays, indicator panel, pinch zoom | `widgets/signal_chart.dart`, `widgets/equity_chart.dart` |
| **File I/O and intents**: CSV in the temporary folder, share sheet | `widgets/backtest_csv.dart`, `services/share_service.dart` |
| **Unit tests** for every new strategy and metric | `test/strategies_test.dart`, `test/backtest_engine_test.dart` |

### Milestone 14: learning and gamification

| Topic | Where |
|---|---|
| **Pure Dart rules** with records and enums with fields | `engine/progress_engine.dart`, `models/progress.dart` |
| **Timer.periodic**: candles appear one by one, play, pause, speed | `viewmodels/replay_view_model.dart` |
| **App lifecycle**: the replay pauses in the background | `screens/replay_screen.dart` |
| **DatePicker, Slider, ChoiceChip, DropdownButtonFormField** | `screens/replay_screen.dart` |
| **Radio** buttons for multiple choice | `screens/quiz_screen.dart` |
| **SQLite** `onUpgrade` to version 5: two new tables | `services/database_helper.dart` |
| **Cloud Firestore** sync of XP, badges and scores | `repositories/account_repository.dart`, `services/firebase_service.dart` |
| **Unit and widget tests** | `test/progress_test.dart`, `test/widget_test.dart` |

### Milestone 15: mobile computing extras

| Topic | Where |
|---|---|
| **App widget** (BroadcastReceiver, RemoteViews, XML layout, PendingIntent) | `PortfolioWidgetProvider.kt`, `res/layout/portfolio_widget.xml`, `services/home_widget_service.dart` |
| **Background work** with WorkManager, in its own isolate | `services/background_scheduler.dart`, `app/background_task.dart` |
| **Battery awareness**: a Stream of battery states, fewer redraws, no animations | `services/battery_service.dart`, `viewmodels/battery_view_model.dart` |
| **Speech recognition** and the microphone permission | `services/speech_service.dart`, `widgets/voice_order_sheet.dart` |
| **Parsing text** with a pure Dart function | `engine/voice_parser.dart` |
| **Unit and widget tests** | `test/mobile_extras_test.dart` |

### Milestone 16: social

| Topic | Where |
|---|---|
| **Firestore query** (`where`, `limit`) and a shared collection | `services/firebase_service.dart`, `repositories/leaderboard_repository.dart` |
| **Firestore security rules** with field validation | `firestore.rules` |
| **Privacy by design**: opt-in, username and percentage only | `viewmodels/leaderboard_view_model.dart`, `models/leaderboard_entry.dart` |
| **Camera** and its runtime permission: scanning QR codes | `views/screens/scan_screen.dart` |
| **Named route that returns a result** | `app/routes.dart`, `views/screens/architect_screen.dart` |
| **Checking untrusted input**, preview and confirm before saving | `engine/strategy_code.dart` |
| **Unit and widget tests** | `test/social_test.dart`, `test/widget_test.dart` |

### Milestone 17: quality

| Topic | Where |
|---|---|
| **Widget tests** for the screens | `test/widget_test.dart` |
| **Integration test** on a device | `integration_test/app_test.dart` |
| **Continuous integration** with GitHub Actions | `.github/workflows/checks.yml` |
| **Crash reporting** | `services/crash_service.dart` |
| **Localisation and right-to-left layout** (`Localizations`, delegates, `intl`) | `l10n/translations.dart`, `l10n/urdu.dart`, `test/l10n_test.dart` |
| **Directional layout** (start and end instead of left and right) | `widgets/coin_card.dart`, the charts |

## Phase 3: UI

Built only with Flutter's own tools (no new packages). Sizes, durations,
curves and glass settings are kept in `app/design_tokens.dart`.

### Milestone 18: design system, candle loader and splash

| Technique | How it works | Where (under `lib/`) |
|---|---|---|
| Design tokens | Named spacing, radii, timing and curves instead of numbers in widgets | `app/design_tokens.dart` |
| Animated background | A `CustomPainter` draws a gradient and two radial glows; a repeating `AnimationController` moves them | `views/widgets/dream_background.dart` |
| Glassmorphism | `BackdropFilter` + `ImageFilter.blur`, clipped, with a gradient border painted on top | `views/widgets/glass.dart` |
| Candle loader | One 1200 ms loop; candle *i* uses `Interval(i × 0.075, i × 0.075 + 0.4)` and a sine pulse, so a wave runs left to right | `views/widgets/candle_loader.dart` |
| Drawing the logo | The logo's rectangles, measured once and drawn with `Canvas` | `views/widgets/logo_art.dart` |
| Pull-to-refresh | `RefreshIndicator.noSpinner` detects the pull; our loader is stacked on top | `views/widgets/candle_refresh.dart` |
| Staggered splash | One controller, one `Interval` per step: candles, stem, dot, spin, name. A tap skips it | `views/screens/splash_screen.dart` |
| Page transition | `PageRouteBuilder` fade-through from the splash | `app/routes.dart` |
| Performance | `RepaintBoundary` round animated parts; painters repaint without rebuilding widgets | the files above |
| Respecting the user | Reduce motion and battery saving stop the animations; battery saving also removes the blur | the files above |

The glass widgets are built and tested in this milestone; screens start using
them in Milestones 19 and 20.

### Milestone 19: navigation

| Technique | How it works | Where (under `lib/`) |
|---|---|---|
| Glass menu | The `Drawer` is see-through; a stronger `BackdropFilter` blur, a top-to-bottom white gradient and teal/gold glows painted inside make the frosted panel | `views/widgets/app_drawer.dart`, `views/widgets/glass.dart` |
| XP ring | A `CustomPainter` draws the track and a `SweepGradient` arc; `TweenAnimationBuilder` fills it from empty | `views/widgets/xp_ring.dart` |
| Staggered entrance | One controller; row *i* uses `Interval(0.4·i/n, 0.4·i/n + 0.6)` with `FadeTransition` + `SlideTransition` (from the right in Urdu) | `views/widgets/app_drawer.dart` |
| Grouped rows | A `Map` of caption → rows; tinted icon squares and `Badge.count` (active alerts, today's challenge) | `views/widgets/app_drawer.dart` |
| Tap highlight | `AnimatedContainer` fades a tinted highlight in behind the tapped row as the menu closes | `views/widgets/app_drawer.dart` |
| Today's P&L | `PortfolioSummary.dayChange` works out what the held coins gained in 24 hours from each ticker's % change (unit-tested) | `models/portfolio_summary.dart` |
| Floating bottom bar | The `BottomNavigationBar` is made see-through and laid over a `GlassSurface`; an `AnimatedAlign` pill slides to the selected tab; selected icons are larger and filled (`activeIcon`) | `views/screens/home_screen.dart` |
| Shared-axis transitions | A `PageTransitionsBuilder` set in the theme: the new screen slides and fades in, the old one slides and fades out (a plain fade with reduce motion) | `app/transitions.dart`, `app/theme.dart` |
| Fade-through between tabs | `AnimatedSwitcher` keyed by the tab index, with `FadeTransition` + `ScaleTransition` | `views/screens/home_screen.dart` |

### Glass on every screen

| Technique | How it works | Where (under `lib/`) |
|---|---|---|
| Theme-level glass | `CardThemeData`, `cardColor`, dialog, bottom sheet and text-box themes use a see-through white fill and a faint 1px edge, so every `Card`, `ExpansionPanel`, sheet and form on every screen matches without changing each screen | `app/theme.dart` |
| Blur only where it counts | List cards are see-through but not blurred (a screen can show ten); the blurred `GlassCard` is kept for one hero card per screen (balance on The Dream, totals on Reality Check, the login form) plus the bar and the menu, so at most 2–3 blurs are on screen | `views/widgets/portfolio_sections.dart`, `views/screens/reality_check_screen.dart`, `views/widgets/auth_form.dart` |
| See-through app bars | `AppBarTheme` with a transparent background, so the animated background runs behind the title | `app/theme.dart` |
| Readable glass | A test blends the card fill over the top and bottom of the background and checks every text colour reaches 4.5:1 | `test/theme_test.dart` |

### Milestone 20: screen-by-screen restyle and micro-interactions

| Technique | How it works | Where (under `lib/`) |
|---|---|---|
| Staggered list entrance | `TweenAnimationBuilder` with an `Interval` that waits `index × 60 ms`, then fades and slides the card up | `views/widgets/motion.dart` (`StaggeredEntrance`), used on The Dream |
| Press feedback | A `Listener` watches the finger and an `AnimatedScale` dips the card to 97% | `views/widgets/motion.dart` (`PressScale`), `views/widgets/coin_card.dart` |
| Shake on a wrong password | `AnimationController` + `sin` for three swings that die away; it plays when a login comes back with an error | `views/widgets/motion.dart` (`Shake`), `views/widgets/auth_form.dart` |
| Chart draws in | A `CustomClipper` reveals the chart from left to right | `views/widgets/motion.dart` (`DrawIn`), `views/screens/price_detail_screen.dart` |
| Gradient under lines | A fading `LinearGradient` under the sparklines (`Path` closed to the bottom) and the equity curve (`BarAreaData`) | `views/widgets/sparkline.dart`, `views/widgets/equity_chart.dart` |
| Richer balance card | Today's P&L (`PortfolioSummary.dayChange`) and a portfolio sparkline from `PortfolioSummary.history` (unit-tested) | `views/widgets/portfolio_sections.dart`, `models/portfolio_summary.dart` |
| Glass chips and glowing buttons | `StatTile`s on the coin page; a coloured `BoxShadow` behind Buy and Sell | `views/widgets/glass.dart`, `views/screens/price_detail_screen.dart` |
| Order filled celebration | An `OverlayEntry` above every screen: a ring then a check mark drawn with `PathMetric.extractPath`, and a burst of tiny candles | `views/widgets/celebration.dart`, `views/widgets/order_sheet.dart` |
| Level-up celebration | `ProgressViewModel.levelUps` counts new levels (not loading); `LevelUpListener` plays the celebration with the level number | `viewmodels/progress_view_model.dart`, `views/widgets/celebration.dart` |
| Sweeping donut | Our own `CustomPainter` doughnut; `TweenAnimationBuilder` grows the drawn angle from 0 to 360° | `views/widgets/allocation_donut.dart`, Reality Check |
| Count-up numbers | `AnimatedNumber(countUp: true)` starts its tween at 0 | `views/widgets/animated_number.dart`, Reality Check tiles |
| Profile cover and badges | A gradient cover, the XP ring avatar, stat tiles, and a badge grid where earned badges glow gold and locked ones are dimmed | `views/screens/profile_screen.dart`, `views/widgets/badge_grid.dart` |
| Leaderboard podium | Steps for the top 3 grow from the floor (first place last); your own place is pinned on a glass bar at the bottom | `views/widgets/podium.dart`, `views/screens/leaderboard_screen.dart` |
| Animated XP bar | The level bar fills from empty with `TweenAnimationBuilder` | `views/screens/progress_screen.dart` |
| Grouped settings | `GlassSection`: a small caption over a glass card of rows | `views/widgets/glass.dart`, `views/screens/settings_screen.dart` |
| Floating empty states | The candles bob on a repeating controller with a different phase each, and the dashed orbit turns | `views/widgets/empty_state.dart` (every empty list) |

Every animation above checks reduce motion (and battery saving) and then shows
the finished state instead. Tests: `test/premium_ui_test.dart`.

## Market data

Public Binance API, no key needed (crypto trades 24/7, which is handy for demos):

- `GET https://api.binance.com/api/v3/klines` for candles
- `GET https://api.binance.com/api/v3/ticker/24hr` for the 24-hour figures
- `GET https://api.binance.com/api/v3/exchangeInfo` for the list of coins to search
- `GET https://open.er-api.com/v6/latest/USD` for the rupee rate
  ([Rates By Exchange Rate API](https://www.exchangerate-api.com))
- `wss://stream.binance.com:9443/ws/<symbol>@ticker` for live prices

Coin logos come from the free CC0 set [spothq/cryptocurrency-icons](https://github.com/spothq/cryptocurrency-icons).
Lesson articles open from Wikipedia.

## Known limits

- When the app is closed, price alerts are checked about every 15 minutes (Android's minimum, and it
  may be later), not at all on a low battery or in battery saver, and a price that only touched the
  target between two checks is missed. Limit orders, stop-loss and take-profit need the app open.
- The home screen widget shows the portfolio value even when the App PIN lock is on.
- Urdu covers the screens. Lessons, quizzes, badges, daily challenges, strategy names and settings,
  error messages from the server, notifications, the home screen widget and exported files stay in
  English. Voice orders are spoken in English.
- Voice orders understand the five default coins, with the amount given as digits.
- Leaderboard returns are worked out on each phone, so a modified app could send a false number.
  A real contest would calculate them on a server.
- A week's return starts from the portfolio value when the app first ran that week (or when the user
  joined), and only updates while the app is open.
- Stop-loss and take-profit are watched only while the app is open, and sell at the price seen then,
  which can be past the target if the market jumps.
- Price alerts and backtests offer the five default coins only.
- The optimiser picks the settings that did best on past prices, which says little about the future.
- The Sharpe ratio assumes a risk-free rate of zero.
- The trade journal stays on the phone, like the trade history.
- A replay and its wallet are not saved; leaving the screen ends it.
- Trade history stays on the phone; the cloud copy holds the wallet and positions, strategies and alerts.
- Favourites and settings belong to the phone and are not synced.
- The App PIN belongs to one phone. It guards against casual access, not against someone who can copy
  the app's data.
- Usernames are not yet checked for uniqueness.
