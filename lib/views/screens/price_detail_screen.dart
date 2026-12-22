import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/ticker.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/price_detail_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../widgets/animated_number.dart';
import '../widgets/coin_icon.dart';
import '../widgets/error_message.dart';
import '../widgets/formatters.dart';
import '../widgets/landscape_chart.dart';
import '../widgets/offline_banner.dart';
import '../widgets/order_sheet.dart';
import '../widgets/price_chart.dart';
import '../widgets/price_flash.dart';
import '../widgets/skeleton.dart';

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

    // A phone held sideways shows only the chart. Tablets are tall enough to
    // keep the normal layout.
    final size = MediaQuery.sizeOf(context);
    if (size.width > size.height && size.height < 600) {
      return LandscapeChart(viewModel: viewModel);
    }

    return Scaffold(
      appBar: AppBar(
        title: Row(
          children: [
            Hero(
              tag: 'coin-${viewModel.symbol}', // same tag as the watchlist
              child: CoinIcon(symbol: viewModel.symbol, size: 32),
            ),
            const SizedBox(width: 12),
            Flexible(child: Text('${coinName(viewModel.symbol)} / USDT')),
          ],
        ),
      ),
      bottomNavigationBar: SafeArea(
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Column(
            mainAxisSize: MainAxisSize.min, // only as tall as its content
            children: [
              Row(
                children: [
                  tradeButton(
                    context.tr('Buy'),
                    OrderSide.buy,
                    context.colors.primary,
                  ),
                  const SizedBox(width: 12),
                  tradeButton(
                    context.tr('Sell'),
                    OrderSide.sell,
                    context.colors.error,
                  ),
                ],
              ),
              const SizedBox(height: 8),
              Text(
                context.tr('Virtual money only. Not financial advice.'),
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
                  context.tr('Showing old prices. {0}', [viewModel.error]),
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
        return const DetailSkeleton();
      }
      return Center(
        child: SingleChildScrollView(
          child: ErrorMessage(
            message: viewModel.error ?? context.tr('No data.'),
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
          alignment: AlignmentDirectional.centerStart,
          child: PriceFlash(
            price: ticker.price,
            child: AnimatedNumber(
              value: ticker.price,
              format: formatPrice,
              style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
            ),
          ),
        ),
        Text(
          context.tr('{0} in 24h', [formatPercent(ticker.changePercent)]),
          style: TextStyle(color: changeColor),
        ),
        const SizedBox(height: 8),
        Align(
          alignment: AlignmentDirectional.centerStart,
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
              ? viewModel.isLoading
                    ? Skeleton(child: SkeletonBox(height: chartHeight))
                    : Center(
                        child: Text(
                          context.tr('No saved chart for this timeframe.'),
                        ),
                      )
              // A new key per timeframe resets zoom and selection.
              : PriceChart(
                  key: ValueKey(viewModel.interval),
                  candles: viewModel.candles,
                ),
        ),
        Text(
          context.tr('Drag to inspect. Pinch with two fingers to zoom.'),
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
              _stat(context, context.tr('24h high'), formatPrice(ticker.high)),
              _stat(context, context.tr('24h low'), formatPrice(ticker.low)),
              _stat(
                context,
                context.tr('24h volume'),
                '${formatPrice(ticker.volume)} ${coinName(ticker.symbol)}',
              ),
            ],
          ),
        ),
      ],
    );
  }

  /// One line of the statistics card. A ListTile cannot fit a long value
  /// beside its title at large font sizes, so this is a plain Row.
  Widget _stat(BuildContext context, String label, String value) {
    // MergeSemantics: a screen reader says the label and value together.
    return MergeSemantics(
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 10),
        child: Row(
          children: [
            Text(label),
            const SizedBox(width: 12),
            Expanded(
              // scaleDown shrinks the number instead of overflowing.
              child: FittedBox(
                fit: BoxFit.scaleDown,
                alignment: AlignmentDirectional.centerEnd,
                child: Text(
                  context.ltr(value),
                  style: TextStyle(
                    fontSize: 17,
                    fontWeight: FontWeight.w600,
                    color: context.colors.onSurface,
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
