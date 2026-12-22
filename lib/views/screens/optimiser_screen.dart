import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/strategy_config.dart';
import '../../viewmodels/architect_view_model.dart';
import '../../viewmodels/optimiser_view_model.dart';
import '../widgets/formatters.dart';
import '../widgets/strategy_summary.dart';

/// Tries many settings for a strategy and lists the best ones.
class OptimiserScreen extends StatelessWidget {
  const OptimiserScreen({super.key, required this.strategy});

  final StrategyConfig strategy;

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<OptimiserViewModel>();
    final best = viewModel.best;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Optimiser'))),
      body: SafeArea(
        child: viewModel.error != null
            ? Center(child: Text(viewModel.error!))
            : best == null
            ? _progress(context, viewModel)
            : ListView(
                padding: const EdgeInsets.all(12),
                children: [
                  Text(
                    context.tr(
                      'Best of {0} combinations for {1}. They fit the past, which does not mean they will work next time.',
                      [viewModel.total, strategy.name],
                    ),
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                  ),
                  const SizedBox(height: 8),
                  for (var i = 0; i < best.length; i++)
                    Card(
                      child: ListTile(
                        leading: Text('${i + 1}'),
                        title: Text(
                          formatPercent(best[i].run.totalReturn),
                          style: TextStyle(
                            color: best[i].run.totalReturn >= 0
                                ? context.colors.primary
                                : context.colors.error,
                          ),
                        ),
                        subtitle: Text(
                          context.tr('{0}\nDrawdown {1}%, {2} trades', [
                            _settings(best[i].params),
                            best[i].run.maxDrawdown.toStringAsFixed(1),
                            best[i].run.trades.length,
                          ]),
                        ),
                        isThreeLine: true,
                        trailing: IconButton(
                          tooltip: context.tr('Save as a new strategy'),
                          icon: const Icon(Icons.save_alt),
                          onPressed: () => _save(context, best[i].params),
                        ),
                      ),
                    ),
                ],
              ),
      ),
    );
  }

  String _settings(Map<String, num> params) =>
      describeStrategy(_copy(params, strategy.name));

  Widget _progress(BuildContext context, OptimiserViewModel viewModel) {
    return Padding(
      padding: const EdgeInsets.all(32),
      child: Column(
        mainAxisAlignment: MainAxisAlignment.center,
        children: [
          // null shows a moving bar until the first message arrives.
          LinearProgressIndicator(
            value: viewModel.total == 0
                ? null
                : viewModel.done / viewModel.total,
          ),
          const SizedBox(height: 12),
          Text(
            context.tr('Tested {0} of {1}', [viewModel.done, viewModel.total]),
          ),
        ],
      ),
    );
  }

  StrategyConfig _copy(Map<String, num> params, String name) => StrategyConfig(
    name: name,
    type: strategy.type,
    params: params,
    createdAt: DateTime.now(),
  );

  Future<void> _save(BuildContext context, Map<String, num> params) async {
    final messenger = ScaffoldMessenger.of(context);
    // Names are limited to 30 characters, like in the strategy form.
    final base = strategy.name.length > 18
        ? strategy.name.substring(0, 18)
        : strategy.name;
    final copy = _copy(params, '$base (optimised)');
    final saved = context.tr('Saved "{0}"', [copy.name]);
    // A new strategy: the original is never overwritten.
    await context.read<ArchitectViewModel>().save(copy);
    messenger.showSnackBar(SnackBar(content: Text(saved)));
  }
}
