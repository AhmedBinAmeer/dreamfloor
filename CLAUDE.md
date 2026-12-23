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

---

# PHASE 2 (Milestones 10–17)

Phase 1 (Milestones 1–9) is complete. Phase 2 makes Dreamfloor deeper and more polished.
All Phase 1 rules still apply: one milestone at a time, MVVM, simple explainable code, comments on
key logic, flutter analyze + flutter test before committing, and a summary of course topics covered.

## Additional packages allowed in Phase 2
Use ONLY these new packages (plus everything allowed in Phase 1). Each one must be explainable in the viva.
- `google_sign_in`: Google login through Firebase Auth
- `local_auth`: fingerprint / face unlock
- `image_picker`: profile avatar from camera or gallery
- `crypto`: salted hash of the App PIN
- Avatar: saved locally with `path_provider`, with a small base64 copy (under 100 KB) in the
  Firestore profile. No `firebase_storage` (it needs a paid plan).
- `home_widget`: Android home screen widget (portfolio value)
- `workmanager`: background price-alert checks when the app is closed
- `battery_plus`: battery-aware update rate
- `speech_to_text`: voice order commands (always opens a pre-filled order sheet to confirm, never trades directly)
- `qr_flutter` + `mobile_scanner`: share/import strategies via QR code (camera)
- `shimmer`: skeleton loaders
- `path_provider`: save CSV exports before sharing
- `intl` + `flutter_localizations`: Urdu language option (RTL)
- `firebase_crashlytics`: crash reporting
- dev only: `integration_test` (Flutter SDK)

Firebase console steps the student must do manually (tell them when needed, do not assume they are done):
enable Google sign-in provider + add SHA-1 fingerprint, enable Crashlytics.

## Phase 2 rules
- Never show other users' emails anywhere (leaderboard uses a chosen username only).
- Biometric / PIN lock must always have a fallback (email + password login).
- Voice commands and QR imports never execute a trade or overwrite data without a confirmation step.
- Background work must be battery-friendly (minimum Android periodic interval, respect battery saver).
- Keep every new feature behind the existing MVVM layers (View → ViewModel → Repository → Service).
- Add the new course-topic mapping for each milestone to README.md.

## Phase 2 milestones

10. **Account depth**: Forgot password (reset email), email verification before first use,
    Google Sign-In, biometric unlock on app resume (local_auth) with an App PIN fallback,
    Profile screen (username, avatar from camera/gallery via image_picker stored locally plus a thumbnail in Firestore,
    member-since date, trading stats), change password, delete account (Firebase + SQLite data,
    confirmation dialog).

11. **UI polish**: Hero animation from coin card to detail screen, mini sparkline charts on each
    watchlist card, animated splash (spinning-top logo spins and settles), shimmer skeleton loaders
    instead of spinners, animated number changes for balance and prices, empty-state illustrations,
    haptic feedback on order fills and alerts, full-screen landscape chart on rotate, support for
    large text sizes and screen-reader labels (Semantics).

12. **Trading depth**: stop-loss and take-profit on positions (filled by the live stream), coin search
    across all Binance USDT pairs (exchangeInfo endpoint, cached in SQLite) with favourites, trade
    journal (note + mood tag per trade, reviewed in Reality Check), PKR display toggle in Settings
    (conversion rate from a free public API or a manual rate the user can edit).

13. **Backtesting depth**: new Strategy subclasses MacdStrategy, BollingerBandsStrategy,
    EmaCrossoverStrategy (registered in StrategyFactory), compare 2–3 strategies on one equity chart,
    buy/sell markers on the price chart, indicator overlays (SMA/EMA lines, RSI panel), extra metrics
    (Sharpe ratio, profit factor, average win/loss), parameter optimiser that grid-searches parameters
    in a background isolate with progress, export results as CSV (path_provider + share_plus).
    Unit tests for every new strategy and metric.

14. **Learning and gamification**: Replay mode (pick a past date; candles replay one by one at a chosen
    speed with play/pause, and the user trades inside the replay with a separate replay wallet),
    quizzes after each Totem lesson (multiple choice, score saved), XP, levels and badges
    (e.g. First trade, First profitable backtest, Survived a 10% drawdown, 7-day streak), daily
    challenge with streak counter. Stored in SQLite and synced to Firestore.

15. **Mobile computing extras**: Android home screen widget showing portfolio value (home_widget),
    background alert checks with workmanager so The Kick works when the app is closed,
    battery-aware mode (battery_plus: slower updates and no animations under 20% battery),
    voice orders with speech_to_text ("buy 500 USDT of bitcoin" opens a pre-filled order sheet).

16. **Social**: weekly leaderboard of % return in Firestore (username only, opt-in in Settings),
    share a strategy as a QR code and import one by scanning with the camera (mobile_scanner),
    with a preview + confirm step before saving. Update Firestore security rules for the leaderboard
    and tell the student exactly what to paste into the console.

17. **Quality**: widget tests for key screens, one integration test (login → buy → check Reality
    Check), GitHub Actions workflow running flutter analyze and flutter test on every push,
    firebase_crashlytics, Urdu language option with RTL layout (intl), final README update with
    an architecture diagram (Mermaid) and the full course-topic mapping, release APK.

---

# PHASE 3: Premium UI (Milestones 18–20)

Goal: replace the basic, default-looking UI with a premium, consistent "dream" design.
**No new packages.** Everything uses Flutter's own tools, so every effect can be explained in the viva:
`BackdropFilter` + `ImageFilter.blur` (glassmorphism), `CustomPainter`, `AnimationController`,
`TweenAnimationBuilder`, `AnimatedSwitcher`, `Hero`, `PageRouteBuilder`, staggered `Interval` curves.

## Phase 3 design rules
- **Design tokens** in `lib/app/design_tokens.dart`: spacing (4, 8, 12, 16, 24, 32), radii (12, 20, 28),
  durations (fast 150ms, normal 300ms, slow 600ms), standard curves (easeOutCubic, easeInOutCubic),
  glass settings (blur, fill opacity, border opacity). No magic numbers in widgets.
- **Glassmorphism** only where it adds depth: cards over the animated background, the bottom
  navigation, the drawer, bottom sheets, dialogs and the app bar when content scrolls under it.
  Glass = blur 16–24, fill white 6–10%, 1px gradient border (white 18% → 4%), soft coloured glow
  instead of hard shadows. Frosted white version for the light theme.
- **Performance**: at most 2–3 blurred layers visible at once. Wrap animated parts in `RepaintBoundary`.
  Keep 60 fps on a mid-range phone.
- **Respect the user**: if `MediaQuery.disableAnimations` is on (reduce motion) or battery-aware mode is
  active, skip decorative animations and use plain fades; replace blur with a solid translucent fill
  in battery-aware mode.
- **Accessibility**: text contrast stays readable on glass (minimum 4.5:1 for body text),
  Semantics labels on loaders ("Loading"), large text sizes must not break layouts.
- Keep MVVM: visual widgets live in `lib/views/widgets/`, no business logic in them.
- Update widget tests that break, add tests for the new shared widgets, and keep flutter analyze clean.
- Add a "Phase 3: UI" section to README.md explaining each technique and where it is used.

## Phase 3 milestones

18. **Design system, candle loader and splash**
    - `design_tokens.dart` (see rules above) and `DreamBackground`: a slow animated gradient
      (midnight → dream purple) with soft teal and gold glow blobs drifting, used behind all main screens.
    - `GlassCard`, `GlassSheet`, `GlassDialog`, `GlassAppBar` shared widgets.
    - `CandleLoader` (CustomPainter): the logo's candles (teal and gold, same layout as the logo,
      with the spinning-top stem and dot). Each candle blinks/pulses in a wave from left to right
      (opacity + slight height change, staggered with `Interval`), the stem dot glows. Sizes:
      `CandleLoader.badge` (20–24px, inline in buttons and list tiles), `.medium` (48px, in cards),
      `.large` (120px, full-screen loading). Replace EVERY `CircularProgressIndicator` and loading
      spinner in the app with it (keep shimmer skeletons for list placeholders).
    - Custom pull-to-refresh that shows the CandleLoader.
    - New splash: candles rise one by one from a baseline (staggered), the stem grows and the dot
      appears, the whole logo does one smooth spin and settles, then the wordmark fades and
      letter-spaces in ("Dream" light + "floor" teal) with the tagline. Max 2.5 s, tap to skip,
      then a fade-through transition to the next screen.

19. **Navigation: drawer, bottom bar and transitions**
    - Drawer redesign as a glass panel over the blurred app:
      - Header: avatar with an animated **XP progress ring** and level badge, username,
        member since, and a mini glass card with portfolio value + today's P&L (teal/coral).
      - Grouped sections with small captions: **Account** (Profile, Progress & badges),
        **Learn** (Totem, Replay), **Tools** (The Kick, Optimiser, Scan strategy QR),
        **Community** (Leaderboard), **App** (Settings).
      - Each item: icon inside a tinted rounded square, title + one-line subtitle, optional badge
        count (e.g. active alerts, unclaimed daily challenge), animated highlight for the current page.
      - Items slide and fade in with a stagger when the drawer opens.
      - Footer: theme toggle, app version, Log out styled in coral with confirmation.
    - Floating glass **bottom navigation bar** with rounded corners, an animated pill indicator that
      slides between tabs, and icons that scale/fill when selected.
    - Custom page transitions with `PageRouteBuilder`: shared-axis (slide + fade) for forward
      navigation, fade-through between tabs, and keep the existing coin Hero animation.

20. **Screen-by-screen premium restyle and micro-interactions**
    - Login/Register: glass form card over the animated background, CandleLoader in the button while
      signing in, shake animation on a wrong password.
    - The Dream: glass hero card with balance, today's P&L and a portfolio sparkline; staggered
      entrance of coin cards; press-scale feedback on cards; refined price flash.
    - Price detail: chart line/candles draw in on load, gradient fill under the line, glass stat chips,
      Buy/Sell buttons with glow; order fill success animation (check mark morph + small burst of
      tiny candles).
    - Reality Check: allocation donut with an animated sweep, glass metric tiles with count-up numbers.
    - Profile: gradient cover, avatar with XP ring, stat tiles, badges grid where earned badges glow
      and locked ones are dimmed.
    - Leaderboard: animated podium for the top 3, your own row pinned at the bottom in glass.
    - Progress: animated XP bar and level-up celebration.
    - Settings, The Kick, Totem, Replay, Deeper Level, The Architect: grouped glass sections,
      consistent spacing and typography, animated empty states drawn with CustomPainter
      (floating candles).
    - Charts and loaders must look right in the light theme as well.
