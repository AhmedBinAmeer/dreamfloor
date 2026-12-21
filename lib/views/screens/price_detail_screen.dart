import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/candle.dart';
import '../../models/ticker.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/price_detail_view_model.dart';
import '../widgets/error_message.dart';
import '../widgets/formatters.dart';
import '../widgets/offline_banner.dart';

/// Price, 24h statistics and recent hourly candles of one coin.
class PriceDetailScreen extends StatelessWidget {
  const PriceDetailScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<PriceDetailViewModel>();
    final ticker = viewModel.ticker;
    final isOffline = context.watch<ConnectivityViewModel>().isOffline;

    return Scaffold(
      appBar: AppBar(title: Text('${coinName(viewModel.symbol)} / USDT')),
      body: SafeArea(
        child: Column(
          children: [
            if (isOffline)
              const OfflineBanner()
            else if (ticker != null && viewModel.error != null)
              Padding(
                padding: const EdgeInsets.all(8),
                child: Text(
                  'Showing old prices. ${viewModel.error}',
                  style: const TextStyle(color: AppColors.lossCoral),
                ),
              ),
            Expanded(child: _body(viewModel, ticker)),
          ],
        ),
      ),
    );
  }

  Widget _body(PriceDetailViewModel viewModel, Ticker? ticker) {
    // Spinner only when there is nothing saved to show yet.
    if (viewModel.isLoading && ticker == null) {
      return const Center(child: CircularProgressIndicator());
    }
    if (ticker == null) {
      return Center(
        child: SingleChildScrollView(
          child: ErrorMessage(
            message: viewModel.error ?? 'No data.',
            onRetry: viewModel.load,
          ),
        ),
      );
    }

    final changeColor = ticker.isUp ? AppColors.neonTeal : AppColors.lossCoral;
    final newestFirst = viewModel.candles.reversed.toList();

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          formatPrice(ticker.price),
          style: const TextStyle(fontSize: 32, fontWeight: FontWeight.w600),
        ),
        Text(
          '${formatPercent(ticker.changePercent)} in 24h',
          style: TextStyle(color: changeColor),
        ),
        const SizedBox(height: 16),
        Card(
          color: AppColors.navy,
          child: Column(
            children: [
              _stat('24h high', formatPrice(ticker.high)),
              _stat('24h low', formatPrice(ticker.low)),
              _stat(
                '24h volume',
                '${formatPrice(ticker.volume)} ${coinName(ticker.symbol)}',
              ),
            ],
          ),
        ),
        const SizedBox(height: 16),
        const Text(
          'Last 24 hourly candles',
          style: TextStyle(fontWeight: FontWeight.w600),
        ),
        for (final candle in newestFirst) _candleRow(candle),
      ],
    );
  }

  Widget _stat(String label, String value) {
    return ListTile(dense: true, title: Text(label), trailing: Text(value));
  }

  Widget _candleRow(Candle candle) {
    final time = candle.openTime; // already in the phone's local time
    final hour = time.hour.toString().padLeft(2, '0');
    final rose = candle.close >= candle.open;

    return ListTile(
      dense: true,
      contentPadding: EdgeInsets.zero,
      leading: Icon(
        rose ? Icons.arrow_upward : Icons.arrow_downward,
        color: rose ? AppColors.neonTeal : AppColors.lossCoral,
      ),
      title: Text('${time.day}/${time.month}  $hour:00'),
      subtitle: Text(
        'High ${formatPrice(candle.high)}  Low ${formatPrice(candle.low)}',
      ),
      trailing: Text(formatPrice(candle.close)),
    );
  }
}
