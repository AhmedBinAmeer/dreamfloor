import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/ticker.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../../viewmodels/watchlist_view_model.dart';
import '../widgets/coin_card.dart';
import '../widgets/error_message.dart';
import '../widgets/offline_banner.dart';
import '../widgets/portfolio_sections.dart';

/// The Dream tab: balance, watchlist, pending orders and positions.
/// Has no Scaffold because HomeScreen provides it.
class DreamScreen extends StatelessWidget {
  const DreamScreen({super.key});

  @override
  Widget build(BuildContext context) {
    // watch: rebuild this widget whenever the ViewModel calls notifyListeners.
    final viewModel = context.watch<WatchlistViewModel>();
    final isOffline = context.watch<ConnectivityViewModel>().isOffline;

    return Column(
      children: [
        if (isOffline) const OfflineBanner(),
        Expanded(child: _content(context, viewModel, isOffline)),
        const Padding(
          padding: EdgeInsets.all(8),
          child: Text(
            'Virtual money only. Not financial advice.',
            style: TextStyle(color: AppColors.mutedText, fontSize: 12),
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

    return RefreshIndicator(
      onRefresh: viewModel.load, // pull down to refresh
      child: ListView(
        physics: const AlwaysScrollableScrollPhysics(),
        padding: const EdgeInsets.all(8),
        children: [
          BalanceHeader(trading: trading),
          ..._watchlist(context, viewModel, tickers, isOffline),
          if (trading.pendingOrders.isNotEmpty) _heading('Pending orders'),
          for (final order in trading.pendingOrders)
            PendingOrderCard(
              order: order,
              onCancel: () => trading.cancelOrder(order),
            ),
          _heading('Open positions'),
          if (trading.positions.isEmpty)
            const Padding(
              padding: EdgeInsets.all(8),
              child: Text(
                'Nothing yet. Tap a coin, then Buy.',
                style: TextStyle(color: AppColors.mutedText),
              ),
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
          const Padding(
            padding: EdgeInsets.all(32),
            child: Center(child: CircularProgressIndicator()),
          ),
      ];
    }

    Widget card(BuildContext context, int index) {
      final ticker = tickers[index];
      return CoinCard(
        ticker: ticker,
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.priceDetail,
          arguments: ticker.symbol, // tells the next screen which coin
        ),
      );
    }

    // Taller cards when the phone uses a large font size.
    final cardHeight = MediaQuery.textScalerOf(context).scale(88);

    return [
      // Offline already has its banner, so only show this when online.
      if (viewModel.error != null && !isOffline)
        Padding(
          padding: const EdgeInsets.all(8),
          child: Text(
            'Showing old prices. ${viewModel.error}',
            style: const TextStyle(color: AppColors.lossCoral),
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
            itemBuilder: card,
          );
        },
      ),
    ];
  }
}
