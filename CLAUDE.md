# Dreamfloor: Project Guide for Claude Code

## What this app is
Dreamfloor is a beginner-friendly **paper trading and strategy backtesting** mobile app, built as the
semester project for **CS-281 Mobile Computing (Air University)**. Users trade live market prices with
virtual money and test trading strategies on historical data. No real money is ever involved.

Tagline: "Trade in the dream. Win in reality."
Theme: inspired by the *idea* of dream levels (training in a world that feels real but has no
real-world consequences). Never use film names, characters, quotes or imagery.

## IMPORTANT: this is a course project
- The code must use the technologies taught in the course (listed below). Do not bring in advanced
  libraries the student hasn't studied unless this file allows them.
- The student must explain every part in a viva. Keep code simple and readable, and add short comments
  on the key logic. After each milestone, explain what was built and which course topic it covers.
- Prefer clarity over cleverness. No code generation tools (no freezed, no build_runner).

## Feature names (use these in the UI)
| Feature            | In-app name      | Description |
|--------------------|------------------|-------------|
| Paper trading      | The Dream        | Buy/sell with a virtual wallet at live prices |
| Backtesting        | Deeper Level     | Replay historical candles and run a strategy on them |
| Strategy builder   | The Architect    | Build rule-based strategies (SMA crossover, RSI, etc.) |
| Price alerts       | The Kick         | Alert when a price crosses a target |
| Learning mode      | Totem            | Guided lessons and first-trade walkthrough |
| Portfolio/results  | Reality Check    | Portfolio value, P&L, trade history, backtest metrics |

## Tech stack (matches the course)
- **Flutter + Dart** (sound null safety), Material 3
- Architecture: **MVVM** following the official Flutter app architecture guide:
  Views (widgets) → ViewModels (`ChangeNotifier`) → Repositories → Services.
  Unidirectional data flow, single source of truth, separation of concerns.
- State management: **provider** package (ChangeNotifierProvider / Consumer)
- Navigation: **named routes** with `Navigator.pushNamed` / `pop`, passing arguments between screens,
  a **route guard** (onboarding + login must be completed before the main app)
- Local database: **SQLite via sqflite** (offline cache of candles, wallet, orders, positions,
  strategies, alerts). Write raw SQL (DDL/DML) so it matches the SQLite lectures.
- Cloud: **Firebase Authentication** (email/password) + **Cloud Firestore** (sync the user profile,
  portfolio summary and saved strategies across devices)
- Networking: **http** package for REST (GET), JSON parsing by hand with `fromJson` factories
- Extras allowed (small, explainable):
  - `web_socket_channel` for live prices
  - `shared_preferences` for settings (theme, onboarding done)
  - `fl_chart` for line/candlestick-style charts (or a CustomPainter)
  - `flutter_local_notifications` for The Kick
  - `connectivity_plus` for online/offline detection
  - `sensors_plus` (accelerometer) for shake-to-refresh
  - `share_plus` to share a backtest result (uses Android intents)
  - `webview_flutter` for opening lesson articles inside Totem
  - `google_fonts` for Poppins (or bundle the font in assets)

## Course topics that MUST visibly appear (for grading)
- **Dart OOP**: abstract class `Strategy` with subclasses `SmaCrossoverStrategy`, `RsiStrategy`,
  `BuyAndHoldStrategy` (abstraction, inheritance, polymorphism); private fields with getters
  (encapsulation) in `Wallet`, `Order`, `Position`
- **Async programming**: Futures, async/await, Streams (WebSocket price stream)
- **Collections**: Lists of candles, Maps of positions by symbol, Sets of watchlist symbols
- **Widgets**: Scaffold, AppBar, BottomNavigationBar, Drawer, TabBar/TabBarView, ListView, GridView,
  Card, ListTile, DataTable, Stack, Expanded/Flexible, responsive layouts
- **Inputs and dialogs**: TextField + Form validation (order amount), DropdownButton (symbol,
  timeframe), Radio (Buy/Sell, Market/Limit), Slider (strategy parameters, % of balance),
  DatePicker (backtest date range), Switch/ToggleButtons (settings), AlertDialog (confirm order),
  SnackBar (feedback), ModalBottomSheet (order form), ExpansionPanel (lessons)
- **Gestures**: tap, long-press, swipe-to-delete (Dismissible) on alerts, pinch/drag on the chart
- **Images**: asset images (logo), network images (coin icons) with error fallback
- **SQLite**: schema creation, insert, fetch, update, delete
- **Firebase**: Auth + Firestore CRUD
- **REST API + JSON**
- **Sensors**: accelerometer shake-to-refresh
- **App lifecycle**: `WidgetsBindingObserver` to close the WebSocket when the app goes to the
  background and reconnect on resume (link this to the Android activity lifecycle in comments)
- **Design patterns**:
  - Singleton: `DatabaseHelper`, `ApiClient`
  - Factory method: `StrategyFactory.create(type, params)`
  - Adapter: `BinanceCandleAdapter` converts the Binance JSON array format into the app's `Candle` model
- **Intents**: share backtest results via share_plus

## Market data
- **Binance public API**, no API key needed, crypto markets run 24/7 (good for demos)
  - REST: `GET https://api.binance.com/api/v3/klines?symbol=BTCUSDT&interval=1h&limit=500`
  - REST: `GET https://api.binance.com/api/v3/ticker/24hr?symbol=BTCUSDT`
  - WebSocket: `wss://stream.binance.com:9443/ws/btcusdt@ticker`
- Default watchlist: BTCUSDT, ETHUSDT, BNBUSDT, SOLUSDT, XRPUSDT
- Cache fetched candles in SQLite so charts and backtests work offline

## Mobile computing behaviour
1. Live prices stream only while the app is in the foreground (lifecycle-aware)
2. Offline-first: show cached data plus an "Offline" banner when there is no connection
3. Backtests run asynchronously (use `compute()`/an isolate for long runs) with a progress indicator
4. Notifications for The Kick (request the Android 13+ notification permission)

## Brand / design system
Colours:
- Midnight `#0B1026` (app background)
- Navy `#141B3D` (surfaces/cards)
- Dream purple `#1A1240` (elevated surfaces, app icon background)
- Neon teal `#2DE2C4` (primary, buy/up)
- Profit gold `#F5C451` (accent, highlights)
- Loss coral `#FF6B6B` (sell/down candles, negative P&L)
- Light text `#EEF0FF`, muted text `#9AA3C7`

Typography: **Poppins**, 600 for headings/wordmark, 400–500 for body. Dark theme by default,
light theme optional via settings. Logo files live in `assets/images/` (copied from `/design`).

## Paper trading rules
- New users start with 100,000 virtual USDT (resettable in settings)
- Market and limit orders, simulated 0.1% fee per trade
- Show "Virtual money only. Not financial advice." on trading screens

## Backtesting
- Strategies: SMA crossover, RSI overbought/oversold, buy-and-hold baseline
- Inputs: symbol, timeframe, date range, starting balance, strategy parameters
- Metrics: total return %, max drawdown %, win rate, number of trades, vs buy-and-hold
- Output: equity curve chart plus trade list (DataTable)

## Folder structure
```
lib/
  main.dart
  app/            routes.dart, theme.dart, route_guard.dart
  models/         candle.dart, order.dart, position.dart, wallet.dart, alert.dart
  strategies/     strategy.dart, sma_crossover.dart, rsi.dart, buy_and_hold.dart, strategy_factory.dart
  services/       api_client.dart, price_socket.dart, database_helper.dart, firebase_service.dart,
                  notification_service.dart, connectivity_service.dart, shake_detector.dart
  adapters/       binance_candle_adapter.dart
  repositories/   market_repository.dart, trading_repository.dart, backtest_repository.dart
  engine/         trading_engine.dart, backtest_engine.dart
  viewmodels/     one ChangeNotifier per screen
  views/          screens/ and widgets/
test/             unit tests for trading_engine, backtest_engine, strategies, adapter
```

## Working rules for Claude Code
- Work one milestone at a time. Finish, run `flutter analyze` and `flutter test`, and make sure
  `flutter run` works on the Android emulator before starting the next milestone.
- After each milestone: summarise the changes, list the course topics covered, and say how to test them.
- Unit-test the trading engine, backtest engine, strategies and adapter (pure Dart).
- Never commit secrets (`google-services.json` is fine for a student Firebase project but keep it out of
  public repos if unsure). Use one commit per milestone with a clear message.

## Milestones
1. Skeleton: theme (colours, Poppins), splash (Stack + logo), named routes, BottomNavigationBar
   (The Dream, Deeper Level, The Architect, Reality Check), Drawer (Totem, The Kick, Settings)
2. Models + OOP + market data: Candle/Order/Position/Wallet models, ApiClient singleton, Binance adapter,
   watchlist screen (ListView/GridView with Cards), price detail screen
3. SQLite: DatabaseHelper singleton, schema, CRUD, offline cache, connectivity banner
4. The Dream: trading engine (with tests), order bottom sheet with form validation, Radio/Slider,
   AlertDialog confirm, SnackBar, positions list
5. Live prices + lifecycle: WebSocket stream, WidgetsBindingObserver, chart with fl_chart, gestures
6. The Architect + Deeper Level: Strategy abstract class + subclasses + StrategyFactory, backtest engine
   (with tests), DatePicker range, results screen with TabBar (Chart / Trades / Stats) and DataTable
7. Firebase: Auth (login/register) + route guard + Firestore sync of profile, portfolio and strategies
8. The Kick + extras: price alerts with local notifications, Dismissible swipe-to-delete,
   shake-to-refresh, share results
9. Totem + Reality Check + polish: onboarding, ExpansionPanel lessons, WebView articles,
   portfolio summary, settings (Switch, ToggleButtons, theme), app icon, release APK
