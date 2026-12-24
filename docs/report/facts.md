# Dreamfloor: facts for the report

Counted on the final code (commit after `1c2569d`, 24 December 2026). The numbers come from the
files in `lib/` and `test/`; the test count is the one printed by `flutter test`
(see `outputs/flutter_test.txt`).

## Size of the project

| What | Count | Where |
|---|---|---|
| Screens | 26 | `lib/views/screens/` (one file each) |
| Widget files | 47 | `lib/views/widgets/` |
| Widget classes (Stateless + Stateful) | 99 | `lib/views/**` |
| ViewModels (`ChangeNotifier`) | 21 | `lib/viewmodels/` |
| Repositories | 14 | `lib/repositories/` |
| Services | 17 | `lib/services/` |
| Models | 18 | `lib/models/` |
| Engines (pure Dart rules) | 7 | `lib/engine/` (trading, backtest, optimiser, progress, leaderboard, strategy QR code, voice parser) |
| Strategies | 6 concrete + 1 abstract | SMA crossover, EMA crossover, RSI, MACD, Bollinger bands, buy and hold; abstract `Strategy`; plus `StrategyFactory` and shared `indicators.dart` |
| Adapters | 1 | `BinanceCandleAdapter` |
| Test files | 23 unit/widget + 1 integration | `test/*_test.dart`, `integration_test/app_test.dart` (+ shared fakes in `test/fake_market_repository.dart`) |
| Tests | 227 unit and widget tests + 1 integration test | 214 `test`/`testWidgets` calls; some sit in loops (e.g. one per theme) |
| Dart lines in `lib/` | 18,884 | all `.dart` files, blank lines and comments included |
| Dart lines in `test/` | 5,474 | plus 94 in `integration_test/` |
| Languages | English and Urdu (right to left) | `lib/l10n/` |
| Milestones | 20 | one commit each (see `commits.txt`) |

## Packages used

| Package | Purpose in Dreamfloor |
|---|---|
| `provider` | State management: ViewModels (`ChangeNotifier`) given to the widget tree |
| `http` | REST calls to Binance (candles, 24h tickers, coin list) and the rupee rate |
| `web_socket_channel` | Live price stream from Binance |
| `sqflite` | Local SQLite database: wallet, orders, positions, candles, strategies, alerts |
| `path` | Builds the database file path |
| `shared_preferences` | Small settings: theme, language, onboarding done, App PIN hash |
| `connectivity_plus` | Online/offline detection for the "Offline" banner |
| `fl_chart` | Candlestick price chart, equity curves, indicator panels |
| `firebase_core` | Starts Firebase |
| `firebase_auth` | Email/password and Google login, email verification, password reset |
| `cloud_firestore` | Cloud copy of profile, portfolio, strategies, alerts, progress; the leaderboard |
| `firebase_crashlytics` | Crash reports |
| `google_sign_in` | Google account picker for Firebase login |
| `local_auth` | Fingerprint / face unlock |
| `crypto` | Salted SHA-256 hash of the App PIN |
| `image_picker` | Profile picture from camera or gallery |
| `path_provider` | Folders for the avatar file and CSV exports |
| `flutter_local_notifications` | Notifications for price alerts (The Kick) and order fills |
| `sensors_plus` | Accelerometer for shake-to-refresh |
| `share_plus` | Share backtest results and CSV files (Android share intent) |
| `webview_flutter` | Lesson articles inside Totem |
| `shimmer` | Skeleton placeholders while lists load |
| `home_widget` | Android home screen widget with the portfolio value |
| `workmanager` | Background price-alert checks while the app is closed |
| `battery_plus` | Battery-aware mode (slower updates, no animations, no blur) |
| `speech_to_text` | Voice orders ("buy 500 USDT of bitcoin") |
| `qr_flutter` | Shows a strategy as a QR code |
| `mobile_scanner` | Scans a strategy QR code with the camera |
| `intl` | Dates and numbers in the app's language |
| `flutter_localizations` | Flutter's own widgets in Urdu, right-to-left layout |
| `cupertino_icons` | Default icon font from the Flutter template |
| *dev:* `flutter_test` | Unit and widget tests |
| *dev:* `integration_test` | The on-device journey test |
| *dev:* `sqflite_common_ffi` | Runs the SQLite tests on a computer |
| *dev:* `flutter_lints` | Lint rules for `flutter analyze` |
| *dev:* `flutter_launcher_icons` | Generates the app icon from the logo |

Phase 3 (Milestones 18–20) added **no packages**: glass, animations and charts use Flutter's own
`BackdropFilter`, `CustomPainter`, `AnimationController` and friends.

## Course topics: where they are used

Paths are under `lib/` unless they start with `test/`.

| Course topic | Where it is used | File |
|---|---|---|
| Abstraction, inheritance, polymorphism | Abstract `Strategy` with six subclasses; the backtest engine calls `signals()` without knowing which one | `strategies/strategy.dart`, `strategies/sma_crossover.dart`, `strategies/rsi.dart`, `strategies/macd.dart`, `strategies/bollinger.dart`, `strategies/ema_crossover.dart`, `strategies/buy_and_hold.dart` |
| Encapsulation | Private fields with getters; balance changes only through methods | `models/wallet.dart`, `models/order.dart`, `models/position.dart` |
| Singleton pattern | One database connection, one HTTP client | `services/database_helper.dart`, `services/api_client.dart` |
| Factory method pattern | Builds a strategy from its type name and parameters | `strategies/strategy_factory.dart` |
| Adapter pattern | Binance's JSON arrays become `Candle` objects | `adapters/binance_candle_adapter.dart` |
| Futures, async/await | Every network, database and Firebase call | `services/api_client.dart`, `repositories/*`, `viewmodels/trading_view_model.dart` |
| Streams | Live prices, connectivity, battery, accelerometer | `services/price_socket.dart`, `services/connectivity_service.dart`, `services/battery_service.dart`, `services/shake_detector.dart` |
| Isolates / `compute` | Backtests and the parameter optimiser run off the UI thread | `engine/backtest_engine.dart`, `engine/optimiser.dart`, `viewmodels/deeper_level_view_model.dart` |
| Collections (List, Map, Set) | Lists of candles, `Map` of positions by symbol, `Set` of watchlist/favourite symbols | `models/candle.dart`, `viewmodels/trading_view_model.dart`, `viewmodels/favourites_view_model.dart` |
| MVVM architecture | View → ViewModel → Repository → Service, one-way data flow | `views/`, `viewmodels/`, `repositories/`, `services/` |
| State management (provider) | `MultiProvider`, `ChangeNotifierProvider`, `context.watch/read` | `main.dart`, `app/routes.dart` |
| Named routes, arguments, route guard | `pushNamed` with arguments; login and onboarding required | `app/routes.dart`, `app/route_guard.dart` |
| Scaffold, AppBar, BottomNavigationBar, Drawer | Main shell with four tabs and the glass menu | `views/screens/home_screen.dart`, `views/widgets/app_drawer.dart` |
| ListView, GridView, Card, ListTile | Watchlist grid, positions, alerts | `views/screens/dream_screen.dart`, `views/widgets/coin_card.dart`, `views/screens/kick_screen.dart` |
| TabBar / TabBarView, DataTable | Backtest results (Chart / Trades / Stats), trade history | `views/screens/backtest_results_screen.dart`, `views/screens/reality_check_screen.dart` |
| Stack, Expanded/Flexible, responsive layout | Splash, floating bottom bar, one/two-column watchlist | `views/screens/splash_screen.dart`, `views/screens/home_screen.dart`, `views/screens/dream_screen.dart` |
| TextField + Form validation | Order amount, login, register, strategy form | `views/widgets/order_sheet.dart`, `views/screens/login_screen.dart`, `views/screens/strategy_form_screen.dart` |
| DropdownButton, DatePicker, Slider | Backtest coin, timeframe and date range; strategy parameters; % of balance | `views/screens/deeper_level_screen.dart`, `views/screens/strategy_form_screen.dart`, `views/widgets/order_sheet.dart` |
| Radio, Switch, ToggleButtons | Buy/Sell and Market/Limit; settings switches; notification types, chart timeframe | `views/widgets/order_sheet.dart`, `views/screens/settings_screen.dart`, `views/screens/price_detail_screen.dart` |
| AlertDialog, SnackBar, ModalBottomSheet | Confirm order, feedback, order form | `views/widgets/order_sheet.dart`, `views/screens/price_detail_screen.dart`, `views/screens/dream_screen.dart` |
| ExpansionPanel | Totem lessons | `views/screens/totem_screen.dart` |
| Gestures: tap, long-press, swipe-to-delete, pinch/drag | Open coin, star a favourite, delete alert, zoom the chart | `views/widgets/coin_card.dart`, `views/screens/kick_screen.dart`, `views/widgets/price_chart.dart` |
| Asset and network images | Logo; coin icons with a fallback letter | `views/screens/splash_screen.dart`, `views/widgets/coin_icon.dart` |
| SQLite: schema, insert, fetch, update, delete | Raw SQL DDL and DML, versioned upgrades (v1 → v5) | `services/database_helper.dart`, `test/database_helper_test.dart` |
| Firebase Auth + Firestore CRUD | Login, register, verify, reset; sync of profile, wallet, strategies, alerts, progress | `services/firebase_service.dart`, `repositories/account_repository.dart` |
| Firestore security rules | Users read/write only their own data; leaderboard fields checked | `../firestore.rules` |
| REST API + JSON (`fromJson`) | Binance klines, ticker, exchangeInfo; rupee rate | `services/api_client.dart`, `models/ticker.dart` |
| WebSocket | Live ticker stream per coin | `services/price_socket.dart` |
| Sensors | Accelerometer shake-to-refresh | `services/shake_detector.dart` |
| App lifecycle | `WidgetsBindingObserver` closes the socket in the background and reopens it on resume | `views/widgets/lifecycle_watcher.dart` |
| Intents | Share results and CSV through Android's share sheet | `services/share_service.dart` |
| Notifications | Price alerts and order fills, Android 13+ permission | `services/notification_service.dart` |
| Offline-first | Cached prices and candles, "Offline" banner | `repositories/market_repository.dart`, `views/widgets/offline_banner.dart` |
| WebView | Lesson articles | `views/screens/article_screen.dart` |
| Camera, biometrics, permissions | Avatar, QR scanning, fingerprint unlock | `services/avatar_picker.dart`, `views/screens/scan_screen.dart`, `services/biometric_service.dart` |
| Background work | WorkManager checks alerts while the app is closed | `app/background_task.dart`, `services/background_scheduler.dart` |
| Home screen widget | Portfolio value on the Android home screen | `services/home_widget_service.dart`, `repositories/home_widget_repository.dart` |
| Battery awareness | Slower updates, no animations, no blur under 20% | `services/battery_service.dart`, `viewmodels/battery_view_model.dart`, `main.dart` |
| Speech recognition | Voice orders open a pre-filled order sheet | `services/speech_service.dart`, `views/widgets/voice_order_sheet.dart` |
| Localisation and RTL | Urdu translations, mirrored layout | `l10n/translations.dart`, `l10n/urdu.dart` |
| Accessibility | `Semantics` labels, large text, contrast tests | `views/widgets/candle_loader.dart`, `views/widgets/xp_ring.dart`, `test/theme_test.dart` |
| Animations | `AnimationController`, `Tween`, staggered `Interval`, `Hero`, `AnimatedSwitcher`, page transitions | `views/screens/splash_screen.dart`, `views/widgets/motion.dart`, `app/transitions.dart` |
| CustomPainter | Candle loader, background, donut, XP ring, celebrations, sparklines | `views/widgets/candle_loader.dart`, `views/widgets/dream_background.dart`, `views/widgets/allocation_donut.dart` |
| Glassmorphism | `BackdropFilter` + `ImageFilter.blur`, gradient borders | `views/widgets/glass.dart` |
| Testing | Unit tests (engines, strategies, adapter), widget tests, one integration test, CI | `test/`, `integration_test/app_test.dart`, `../.github/workflows/checks.yml` |
| Crash reporting | Flutter and platform errors sent to Crashlytics | `services/crash_service.dart` |

The README has a longer table per milestone (techniques and files for Milestones 10–20).
