import 'dart:async';

import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/portfolio_summary.dart';
import '../../models/ticker.dart';
import '../../services/shake_detector.dart';
import '../../viewmodels/battery_view_model.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/favourites_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/settings_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../../viewmodels/watchlist_view_model.dart';
import '../widgets/candle_refresh.dart';
import '../widgets/coin_card.dart';
import '../widgets/empty_state.dart';
import '../widgets/error_message.dart';
import '../widgets/formatters.dart';
import '../widgets/motion.dart';
import '../widgets/offline_banner.dart';
import '../widgets/portfolio_sections.dart';
import '../widgets/skeleton.dart';

/// The Dream tab: balance, watchlist, pending orders and positions.
/// Has no Scaffold because HomeScreen provides it.
class DreamScreen extends StatefulWidget {
  const DreamScreen({super.key});

  @override
  State<DreamScreen> createState() => _DreamScreenState();
}

class _DreamScreenState extends State<DreamScreen> {
  // Listens to the accelerometer only while this tab exists.
  StreamSubscription<void>? _shakes;

  @override
  void initState() {
    super.initState();
    _shakes = context.read<ShakeDetector>().shakes.listen(
      (_) => _onShake(),
      onError: (_) {}, // a device without the sensor just cannot shake
    );
  }

  @override
  void dispose() {
    _shakes?.cancel(); // switches the sensor off again
    super.dispose();
  }

  void _onShake() {
    // Ignore shakes while another screen or a dialog is on top.
    if (!mounted || !(ModalRoute.of(context)?.isCurrent ?? false)) return;
    if (!context.read<SettingsViewModel>().shakeToRefresh) return;
    context.read<WatchlistViewModel>().load();
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(context.tr('Refreshing prices'))));
  }

  Future<void> _toggleFavourite(String symbol) async {
    final messenger = ScaffoldMessenger.of(context);
    // Both texts are read before the wait.
    final addedText = context.tr('{0} added to favourites', [coinName(symbol)]);
    final removedText = context.tr('{0} removed from favourites', [
      coinName(symbol),
    ]);
    final added = await context.read<FavouritesViewModel>().toggle(symbol);
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(content: Text(added ? addedText : removedText)));
  }

  @override
  Widget build(BuildContext context) {
    // watch: rebuild this widget whenever the ViewModel calls notifyListeners.
    final viewModel = context.watch<WatchlistViewModel>();
    final isOffline = context.watch<ConnectivityViewModel>().isOffline;

    return Column(
      children: [
        if (isOffline) const OfflineBanner(),
        if (context.watch<BatteryViewModel>().isSaving)
          ListTile(
            dense: true,
            leading: Icon(Icons.battery_alert),
            title: Text(
              context.tr('Low battery: slower updates, no animations'),
            ),
          ),
        Expanded(child: _content(context, viewModel, isOffline)),
        Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            context.tr('Virtual money only. Not financial advice.'),
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
        ),
      ],
    );
  }

  Widget _content(
    BuildContext context,
    WatchlistViewModel viewModel,
    bool isOffline,
  ) {
    final trading = context.watch<TradingViewModel>();
    final live = context.watch<LivePriceViewModel>();
    // Live price if there is one, otherwise the fetched or cached one.
    final tickers = [
      for (final t in viewModel.tickers) live.latest(t.symbol) ?? t,
    ];
    // Latest price of each coin, for the profit and loss of positions.
    final prices = {for (final t in tickers) t.symbol: t.price};
    // Coins found with the search are not on the list, but are streamed.
    for (final position in trading.positions) {
      final ticker = live.latest(position.symbol);
      if (ticker != null) prices[position.symbol] = ticker.price;
    }

    return CandleRefresh(
      onRefresh: viewModel.load, // pull down to refresh
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        children: [
          BalanceHeader(
            trading: trading,
            today: PortfolioSummary.dayChange(trading.positions, {
              for (final t in tickers) t.symbol: t,
              for (final p in trading.positions)
                if (live.latest(p.symbol) != null)
                  p.symbol: live.latest(p.symbol)!,
            }),
            history: PortfolioSummary.history(
              trading.wallet.balance,
              trading.positions,
              {
                for (final p in trading.positions)
                  p.symbol: viewModel.sparkline(p.symbol),
              },
            ),
          ),
          ..._watchlist(context, viewModel, tickers, isOffline),
          if (trading.pendingOrders.isNotEmpty)
            _heading(context.tr('Pending orders')),
          for (final order in trading.pendingOrders)
            PendingOrderCard(
              order: order,
              onCancel: () => trading.cancelOrder(order),
            ),
          _heading(context.tr('Open positions')),
          if (trading.positions.isEmpty)
            EmptyState(
              icon: Icons.account_balance_wallet_outlined,
              message: context.tr('Nothing yet. Tap a coin, then Buy.'),
            ),
          ListView.builder(
            // Sized to its content; the outer list does the scrolling.
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            itemCount: trading.positions.length,
            itemBuilder: (context, index) {
              final position = trading.positions[index];
              final price = prices[position.symbol];
              return PositionCard(
                position: position,
                pnl: price == null
                    ? null
                    : trading.unrealisedPnl(position, price),
              );
            },
          ),
        ],
      ),
    );
  }

  Widget _heading(String text) {
    return Padding(
      padding: const EdgeInsets.fromLTRB(8, 16, 8, 4),
      child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
    );
  }

  /// The coin cards, or a spinner or error while there are none.
  List<Widget> _watchlist(
    BuildContext context,
    WatchlistViewModel viewModel,
    List<Ticker> tickers,
    bool isOffline,
  ) {
    // Nothing to show yet: either still loading or the request failed.
    if (tickers.isEmpty) {
      return [
        if (viewModel.error != null)
          ErrorMessage(message: viewModel.error!, onRetry: viewModel.load)
        else
          const ListSkeleton(),
      ];
    }

    // Favourites first; the rest keep their usual order.
    final favourites = context.watch<FavouritesViewModel>();
    final sorted = [
      ...tickers.where((t) => favourites.isFavourite(t.symbol)),
      ...tickers.where((t) => !favourites.isFavourite(t.symbol)),
    ];

    Widget card(BuildContext context, int index) {
      final ticker = sorted[index];
      return CoinCard(
        // The key keeps each card's own state when the order changes.
        key: ValueKey(ticker.symbol),
        ticker: ticker,
        isFavourite: favourites.isFavourite(ticker.symbol),
        closes: viewModel.sparkline(ticker.symbol),
        onLongPress: () => _toggleFavourite(ticker.symbol),
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.priceDetail,
          arguments: ticker.symbol, // tells the next screen which coin
        ),
      );
    }

    // Taller cards when the phone uses a large font size.
    final cardHeight = MediaQuery.textScalerOf(context).scale(100);

    return [
      // Offline already has its banner, so only show this when online.
      if (viewModel.error != null && !isOffline)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            context.tr('Showing old prices. {0}', [viewModel.error]),
            style: TextStyle(color: context.colors.error),
          ),
        ),
      // Responsive: one column on phones, two on wide screens.
      LayoutBuilder(
        builder: (context, constraints) {
          return GridView.builder(
            shrinkWrap: true,
            physics: const NeverScrollableScrollPhysics(),
            padding: EdgeInsets.zero,
            gridDelegate: SliverGridDelegateWithFixedCrossAxisCount(
              crossAxisCount: constraints.maxWidth < 600 ? 1 : 2,
              mainAxisExtent: cardHeight,
            ),
            itemCount: tickers.length,
            // The cards come in one after another.
            itemBuilder: (context, index) =>
                StaggeredEntrance(index: index, child: card(context, index)),
          );
        },
      ),
    ];
  }
}
