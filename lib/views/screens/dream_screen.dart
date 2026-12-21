import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/watchlist_view_model.dart';
import '../widgets/coin_card.dart';
import '../widgets/error_message.dart';
import '../widgets/offline_banner.dart';

/// The Dream tab: the watchlist. Has no Scaffold because HomeScreen provides it.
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
    final tickers = viewModel.tickers;

    // Nothing to show yet: either still loading or the request failed.
    if (tickers.isEmpty) {
      if (viewModel.error != null) {
        return Center(
          child: SingleChildScrollView(
            child: ErrorMessage(
              message: viewModel.error!,
              onRetry: viewModel.load,
            ),
          ),
        );
      }
      return const Center(child: CircularProgressIndicator());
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

    return RefreshIndicator(
      onRefresh: viewModel.load, // pull down to refresh
      child: Column(
        children: [
          // Offline already has its banner, so only show this when online.
          if (viewModel.error != null && !isOffline)
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(
                'Showing old prices. ${viewModel.error}',
                style: const TextStyle(color: AppColors.lossCoral),
              ),
            ),
          Expanded(
            // Responsive: a list on phones, a grid on wide screens.
            child: LayoutBuilder(
              builder: (context, constraints) {
                if (constraints.maxWidth < 600) {
                  return ListView.builder(
                    physics: const AlwaysScrollableScrollPhysics(),
                    padding: const EdgeInsets.all(8),
                    itemExtent: cardHeight,
                    itemCount: tickers.length,
                    itemBuilder: card,
                  );
                }
                return GridView.builder(
                  physics: const AlwaysScrollableScrollPhysics(),
                  padding: const EdgeInsets.all(8),
                  gridDelegate: SliverGridDelegateWithMaxCrossAxisExtent(
                    maxCrossAxisExtent: 420,
                    mainAxisExtent: cardHeight,
                  ),
                  itemCount: tickers.length,
                  itemBuilder: card,
                );
              },
            ),
          ),
        ],
      ),
    );
  }
}
