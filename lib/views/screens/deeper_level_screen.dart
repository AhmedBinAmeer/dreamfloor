import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/candle_loader.dart';
import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/progress.dart';
import '../../models/strategy_config.dart';
import '../../viewmodels/architect_view_model.dart';
import '../../viewmodels/deeper_level_view_model.dart';
import '../../viewmodels/progress_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';
import '../widgets/progress_messages.dart';

/// Deeper Level tab: choose what to test, then run the backtest.
class DeeperLevelScreen extends StatefulWidget {
  const DeeperLevelScreen({super.key});

  @override
  State<DeeperLevelScreen> createState() => _DeeperLevelScreenState();
}

class _DeeperLevelScreenState extends State<DeeperLevelScreen> {
  final _balanceController = TextEditingController(text: '10000');

  @override
  void dispose() {
    _balanceController.dispose();
    super.dispose();
  }

  Future<void> _pickDate(DeeperLevelViewModel viewModel, bool isStart) async {
    // The DatePicker returns null if the user cancels.
    final date = await showDatePicker(
      context: context,
      initialDate: isStart ? viewModel.from : viewModel.to,
      firstDate: DateTime(2018),
      lastDate: DateTime.now(),
    );
    if (date == null) return;
    viewModel.changed(
      () => isStart ? viewModel.from = date : viewModel.to = date,
    );
  }

  Future<void> _run(
    DeeperLevelViewModel viewModel,
    StrategyConfig strategy,
  ) async {
    final balance = double.tryParse(_balanceController.text.trim()) ?? 0;
    final result = await viewModel.run(
      strategy,
      balance,
      others: context
          .read<ArchitectViewModel>()
          .strategies
          .where((s) => s.id != strategy.id)
          .where((s) => viewModel.compareIds.contains(s.id))
          .toList(),
    );
    if (result == null || !mounted) return;
    final messenger = ScaffoldMessenger.of(context);
    final progress = context.read<ProgressViewModel>();
    Navigator.pushNamed(context, AppRoutes.results, arguments: result);
    showProgressMessages(
      messenger,
      await progress.record(
        ActivityType.backtest,
        totalReturn: result.strategy.totalReturn,
        maxDrawdown: result.strategy.maxDrawdown,
      ),
    );
  }

  Future<void> _optimise(
    DeeperLevelViewModel viewModel,
    StrategyConfig strategy,
  ) async {
    final balance = double.tryParse(_balanceController.text.trim()) ?? 0;
    final request = await viewModel.prepareOptimiser(strategy, balance);
    if (request == null || !mounted) return;
    Navigator.pushNamed(
      context,
      AppRoutes.optimiser,
      arguments: (request: request, strategy: strategy),
    );
  }

  @override
  Widget build(BuildContext context) {
    final strategies = context.watch<ArchitectViewModel>().strategies;
    final viewModel = context.watch<DeeperLevelViewModel>();

    if (strategies.isEmpty) {
      return Center(
        child: SingleChildScrollView(
          child: EmptyState(
            icon: Icons.layers_outlined,
            message: context.tr(
              'Create a strategy in The Architect first, then test it here.',
            ),
          ),
        ),
      );
    }

    // The chosen strategy may have been deleted since.
    final strategy = strategies.firstWhere(
      (s) => s.id == viewModel.strategyId,
      orElse: () => strategies.first,
    );
    final busy = viewModel.isRunning;

    return ListView(
      padding: const EdgeInsets.all(16),
      children: [
        _dropdown<int>(
          label: context.tr('Strategy'),
          value: strategy.id!,
          options: {for (final s in strategies) s.id!: s.name},
          onChanged: busy
              ? null
              : (id) => viewModel.changed(() {
                  viewModel.strategyId = id;
                  viewModel.compareIds.remove(id);
                }),
        ),
        if (strategies.length > 1) ...[
          const SizedBox(height: 8),
          Text(context.tr('Compare with (up to 2)')),
          Wrap(
            spacing: 8,
            children: [
              for (final other in strategies)
                if (other.id != strategy.id)
                  FilterChip(
                    label: Text(other.name),
                    selected: viewModel.compareIds.contains(other.id),
                    onSelected: busy
                        ? null
                        : (on) => viewModel.toggleCompare(other.id!, on),
                  ),
            ],
          ),
        ],
        _dropdown<String>(
          label: context.tr('Coin'),
          value: viewModel.symbol,
          options: {for (final s in viewModel.symbols) s: coinName(s)},
          onChanged: busy
              ? null
              : (s) => viewModel.changed(() => viewModel.symbol = s),
        ),
        _dropdown<String>(
          label: context.tr('Timeframe'),
          value: viewModel.interval,
          options: {for (final i in viewModel.intervals) i: i},
          onChanged: busy
              ? null
              : (i) => viewModel.changed(() => viewModel.interval = i),
        ),
        const SizedBox(height: 12),
        Row(
          children: [
            Expanded(
              child: OutlinedButton(
                onPressed: busy ? null : () => _pickDate(viewModel, true),
                child: Text(
                  context.tr('From {0}', [formatDate(viewModel.from)]),
                ),
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: OutlinedButton(
                onPressed: busy ? null : () => _pickDate(viewModel, false),
                child: Text(context.tr('To {0}', [formatDate(viewModel.to)])),
              ),
            ),
          ],
        ),
        TextField(
          controller: _balanceController,
          enabled: !busy,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          decoration: InputDecoration(
            labelText: context.tr('Starting balance (USDT)'),
          ),
        ),
        const SizedBox(height: 16),
        if (viewModel.error != null)
          Text(viewModel.error!, style: TextStyle(color: context.colors.error)),
        if (busy) ...[
          const Center(child: CandleLoader.medium()), // while we wait
          const SizedBox(height: 8),
          Text(viewModel.status!, textAlign: TextAlign.center),
          const SizedBox(height: 8),
        ],
        FilledButton(
          onPressed: busy ? null : () => _run(viewModel, strategy),
          child: Text(context.tr('Run backtest')),
        ),
        if (strategy.type != 'buyAndHold')
          TextButton.icon(
            onPressed: busy ? null : () => _optimise(viewModel, strategy),
            icon: const Icon(Icons.tune),
            label: Text(context.tr('Optimise settings')),
          ),
        TextButton.icon(
          onPressed: busy
              ? null
              : () => Navigator.pushNamed(context, AppRoutes.replay),
          icon: const Icon(Icons.history),
          label: Text(context.tr('Replay a past day')),
        ),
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

  /// A labelled DropdownButton. [options] maps each value to its text.
  Widget _dropdown<T>({
    required String label,
    required T value,
    required Map<T, String> options,
    required void Function(T)? onChanged,
  }) {
    return InputDecorator(
      decoration: InputDecoration(labelText: label),
      child: DropdownButtonHideUnderline(
        child: DropdownButton<T>(
          value: value,
          isExpanded: true,
          isDense: true,
          items: [
            for (final option in options.entries)
              DropdownMenuItem(value: option.key, child: Text(option.value)),
          ],
          // A null onChanged disables the dropdown.
          onChanged: onChanged == null ? null : (v) => onChanged(v as T),
        ),
      ),
    );
  }
}
