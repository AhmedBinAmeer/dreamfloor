import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/ticker.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/price_detail_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../widgets/error_message.dart';
import '../widgets/formatters.dart';
import '../widgets/offline_banner.dart';
import '../widgets/order_sheet.dart';
import '../widgets/price_chart.dart';
import '../widgets/price_flash.dart';

/// Live price, chart and 24h statistics of one coin.
class PriceDetailScreen extends StatelessWidget {
  const PriceDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PriceDetailViewModel>();
    final ticker = viewModel.ticker;
    final isOffline = context.watch<ConnectivityViewModel>().isOffline;
    final isLoaded = context.watch<TradingViewModel>().isLoaded;
    final live = context.watch<LivePriceViewModel>();
    // Trading needs a recent price, not a cached one.
    final canTrade = isLoaded && !isOffline && live.isRecent(viewModel.symbol);

    Widget tradeButton(String label, OrderSide side, Color color) {
      return Expanded(
        child: FilledButton(
          style: FilledButton.styleFrom(backgroundColor: color),
          // A null onPressed greys the button out.
          onPressed: canTrade
              ? () => showModalBottomSheet<void>(
                  context: context,
                  isScrollControlled: true, // lets the sheet grow taller
                  useSafeArea: true,
                  builder: (context) => OrderSheet(
                    symbol: viewModel.symbol,
                    price: ticker!.price,
                    side: side,
                  ),
                )
              : null,
          child: Text(label),
        ),
      );
    }

    return Scaffold(
      appBar: AppBar(title: Text('${coinName(viewModel.symbol)} / USDT')),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min, // only as tall as its content
            children: [
              Row(
                children: [
                  tradeButton('Buy', OrderSide.buy, context.colors.primary),
                  const SizedBox(width: 12),
                  tradeButton('Sell', OrderSide.sell, context.colors.error),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                'Virtual money only. Not financial advice.',
                style: TextStyle(
                  color: context.colors.onSurfaceVariant,
                  fontSize: 12,
                ),
              ),
            ],
          ),
        ),
      ),
      body: SafeArea(
        child: Column(
          children: [
            if (isOffline)
              const OfflineBanner()
            else if (ticker != null &&
                viewModel.error != null &&
                !live.isRecent(viewModel.symbol))
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Showing old prices. ${viewModel.error}',
                  style: TextStyle(color: context.colors.error),
                ),
              ),
            Expanded(
              // LayoutBuilder tells us how much height there is to fill.
              child: LayoutBuilder(
                builder: (context, constraints) {
                  // Room needed by the price, buttons and stats card.
                  final others = MediaQuery.textScalerOf(context).scale(335);
                  final chartHeight = (constraints.maxHeight - others).clamp(
                    260.0,
                    600.0,
                  );
                  return _body(context, viewModel, ticker, chartHeight);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _body(
    BuildContext context,
    PriceDetailViewModel viewModel,
    Ticker? ticker,
    double chartHeight,
  ) {
    if (ticker == null) {
      // Spinner only when there is nothing saved to show yet.
      if (viewModel.isLoading) {
        return const Center(child: CircularProgressIndicator());
      }
      return Center(
        child: SingleChildScrollView(
          child: ErrorMessage(
            message: viewModel.error ?? 'No data.',
            onRetry: viewModel.load,
          ),
        ),
      );
    }

    final changeColor = ticker.isUp
        ? context.colors.primary
        : context.colors.error;
    final intervals = PriceDetailViewModel.intervals.keys.toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Align(
          alignment: Alignment.centerLeft,
          child: PriceFlash(
            price: ticker.price,
            child: Text(
              formatPrice(ticker.price),
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        Text(
          '${formatPercent(ticker.changePercent)} in 24h',
          style: TextStyle(color: changeColor),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: Alignment.centerLeft,
          child: ToggleButtons(
            // One bool per button says which is selected.
            isSelected: [for (final i in intervals) i == viewModel.interval],
            onPressed: (index) => viewModel.setInterval(intervals[index]),
            borderRadius: BorderRadius.circular(8),
            children: [for (final i in intervals) Text(i)],
          ),
        ),
        const SizedBox(height: 8),
        SizedBox(
          height: chartHeight,
          child: viewModel.candles.isEmpty
              ? Center(
                  child: viewModel.isLoading
                      ? const CircularProgressIndicator()
                      : const Text('No saved chart for this timeframe.'),
                )
              // A new key per timeframe resets zoom and selection.
              : PriceChart(
                  key: ValueKey(viewModel.interval),
                  candles: viewModel.candles,
                ),
        ),
        Text(
          'Drag to inspect. Pinch with two fingers to zoom.',
          style: TextStyle(
            color: context.colors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
        const SizedBox(height: 16),
        Card(
          color: context.colors.surfaceContainer,
          child: Column(
            children: [
              _stat(context, '24h high', formatPrice(ticker.high)),
              _stat(context, '24h low', formatPrice(ticker.low)),
              _stat(
                context,
                '24h volume',
                '${formatPrice(ticker.volume)} ${coinName(ticker.symbol)}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _stat(BuildContext context, String label, String value) {
    return ListTile(
      dense: true,
      title: Text(label),
      trailing: Text(
        value,
        style: TextStyle(
          fontSize: 17,
          fontWeight: FontWeight.w600,
          color: context.colors.onSurface,
        ),
      ),
    );
  }
}
