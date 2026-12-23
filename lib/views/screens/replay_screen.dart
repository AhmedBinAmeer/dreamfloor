import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/candle_loader.dart';
import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/progress.dart';
import '../../repositories/market_repository.dart';
import '../../viewmodels/deeper_level_view_model.dart' show startOfDay;
import '../../viewmodels/price_detail_view_model.dart';
import '../../viewmodels/progress_view_model.dart';
import '../../viewmodels/replay_view_model.dart';
import '../widgets/formatters.dart';
import '../widgets/price_chart.dart';
import '../widgets/progress_messages.dart';

/// Replay mode: relive a past date candle by candle and trade inside it.
class ReplayScreen extends StatefulWidget {
  const ReplayScreen({super.key});

  @override
  State<ReplayScreen> createState() => _ReplayScreenState();
}

class _ReplayScreenState extends State<ReplayScreen>
    with WidgetsBindingObserver {
  String _symbol = 'BTCUSDT';
  String _interval = '1h';
  DateTime _date = startOfDay(daysAgo: 60);
  double _part = 0.5; // how much of the money or coins one tap trades

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Like Android's onPause: nobody is watching, so stop the replay.
  @override
  void didChangeAppLifecycleState(AppLifecycleState state) {
    if (state != AppLifecycleState.resumed) {
      context.read<ReplayViewModel>().pause();
    }
  }

  Future<void> _pickDate() async {
    final date = await showDatePicker(
      context: context,
      initialDate: _date,
      firstDate: DateTime(2018),
      lastDate: startOfDay(daysAgo: 1),
    );
    if (date != null) setState(() => _date = date);
  }

  Future<void> _trade(bool Function() trade) async {
    if (!trade()) return;
    final messenger = ScaffoldMessenger.of(context);
    final messages = await context.read<ProgressViewModel>().record(
      ActivityType.replayTrade,
    );
    showProgressMessages(messenger, messages);
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ReplayViewModel>();
    return Scaffold(
      appBar: AppBar(
        title: Text(
          viewModel.hasStarted
              ? context.tr('Replay {0}', [coinName(viewModel.symbol)])
              : context.tr('Replay mode'),
        ),
        actions: [
          if (viewModel.hasStarted)
            IconButton(
              tooltip: context.tr('Choose another date'),
              icon: const Icon(Icons.restart_alt),
              onPressed: viewModel.stop,
            ),
        ],
      ),
      body: viewModel.hasStarted ? _player(viewModel) : _setup(viewModel),
    );
  }

  Widget _setup(ReplayViewModel viewModel) {
    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        Text(
          context.tr(
            'Pick a day in the past. The candles after it appear one by one, and you trade with a separate replay wallet of 10,000 USDT.',
          ),
        ),
        const SizedBox(height: 12),
        DropdownButtonFormField<String>(
          initialValue: _symbol,
          decoration: InputDecoration(labelText: context.tr('Coin')),
          items: [
            for (final s in MarketRepository.watchlist)
              DropdownMenuItem(value: s, child: Text(coinName(s))),
          ],
          onChanged: (s) => setState(() => _symbol = s!),
        ),
        DropdownButtonFormField<String>(
          initialValue: _interval,
          decoration: InputDecoration(labelText: context.tr('Timeframe')),
          items: [
            for (final i in PriceDetailViewModel.intervals.keys)
              DropdownMenuItem(value: i, child: Text(i)),
          ],
          onChanged: (i) => setState(() => _interval = i!),
        ),
        const SizedBox(height: 12),
        OutlinedButton(
          onPressed: _pickDate,
          child: Text(context.tr('Start on {0}', [formatDate(_date)])),
        ),
        const SizedBox(height: 16),
        if (viewModel.error != null)
          Text(viewModel.error!, style: TextStyle(color: context.colors.error)),
        if (viewModel.isLoading) const Center(child: CandleLoader.medium()),
        FilledButton(
          onPressed: viewModel.isLoading
              ? null
              : () => viewModel.start(_symbol, _interval, _date),
          child: Text(context.tr('Start replay')),
        ),
      ],
    );
  }

  Widget _player(ReplayViewModel viewModel) {
    final coin = coinName(viewModel.symbol);
    final profit = viewModel.profit;
    final now = viewModel.shown.last.openTime;
    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        Text(
          context.ltr(
            '${formatDate(now)} ${now.hour.toString().padLeft(2, '0')}:00   '
            '${formatPrice(viewModel.price)} USDT',
          ),
          style: Theme.of(context).textTheme.titleMedium,
        ),
        SizedBox(height: 260, child: PriceChart(candles: viewModel.shown)),
        Row(
          children: [
            IconButton.filled(
              tooltip: viewModel.isPlaying
                  ? context.tr('Pause')
                  : context.tr('Play'),
              icon: Icon(viewModel.isPlaying ? Icons.pause : Icons.play_arrow),
              onPressed: viewModel.isFinished
                  ? null
                  : viewModel.isPlaying
                  ? viewModel.pause
                  : viewModel.play,
            ),
            IconButton(
              tooltip: context.tr('Next candle'),
              icon: const Icon(Icons.skip_next),
              onPressed: viewModel.isFinished ? null : viewModel.step,
            ),
            Expanded(
              child: Wrap(
                alignment: WrapAlignment.end,
                spacing: 4,
                children: [
                  for (final speed in ReplayViewModel.speeds)
                    ChoiceChip(
                      label: Text('${speed}x'),
                      selected: viewModel.speed == speed,
                      onSelected: (_) => viewModel.setSpeed(speed),
                    ),
                ],
              ),
            ),
          ],
        ),
        Text(
          viewModel.isFinished
              ? context.tr('Replay finished.')
              : context.tr('{0} candles to go', [viewModel.remaining]),
        ),
        Card(
          child: ListTile(
            title: Text(
              context.tr('Value {0} USDT', [formatMoney(viewModel.value)]),
            ),
            subtitle: Text(
              context.tr('Cash {0} USDT\nHolding {1} {2}', [
                formatMoney(viewModel.balance),
                formatQuantity(viewModel.holding),
                coin,
              ]),
            ),
            trailing: Text(
              context.ltr('${profit >= 0 ? '+' : ''}${formatMoney(profit)}'),
              style: TextStyle(
                fontWeight: FontWeight.w600,
                color: profit >= 0
                    ? context.colors.primary
                    : context.colors.error,
              ),
            ),
          ),
        ),
        Slider(
          value: _part,
          min: 0.25,
          max: 1,
          divisions: 3,
          label: '${(_part * 100).round()}%',
          semanticFormatterCallback: (v) =>
              context.tr('{0} percent', [(v * 100).round()]),
          onChanged: (v) => setState(() => _part = v),
        ),
        Row(
          children: [
            Expanded(
              child: FilledButton(
                onPressed: () => _trade(() => viewModel.buy(_part)),
                child: Text(context.tr('Buy {0}%', [(_part * 100).round()])),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: FilledButton(
                style: FilledButton.styleFrom(
                  backgroundColor: context.colors.error,
                  foregroundColor: context.colors.onError,
                ),
                onPressed: viewModel.holding > 0
                    ? () => _trade(() => viewModel.sell(_part))
                    : null,
                child: Text(context.tr('Sell {0}%', [(_part * 100).round()])),
              ),
            ),
          ],
        ),
        if (viewModel.error != null)
          Text(viewModel.error!, style: TextStyle(color: context.colors.error)),
        const SizedBox(height: 8),
        Text(
          context.tr('Virtual money only. Not financial advice.'),
          textAlign: TextAlign.center,
          style: TextStyle(
            color: context.colors.onSurfaceVariant,
            fontSize: 12,
          ),
        ),
      ],
    );
  }
}
