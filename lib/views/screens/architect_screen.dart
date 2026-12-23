import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../models/strategy_config.dart';
import '../../viewmodels/architect_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/strategy_import.dart';
import '../widgets/strategy_qr.dart';
import '../widgets/strategy_summary.dart';

/// The Architect tab: the saved strategies.
class ArchitectScreen extends StatelessWidget {
  const ArchitectScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ArchitectViewModel>();
    final strategies = viewModel.strategies;

    return Column(
      children: [
        Expanded(
          child: strategies.isEmpty
              ? Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.architecture,
                      message: context.tr(
                        'No strategies yet. Design your first one.',
                      ),
                    ),
                  ),
                )
              : ListView.builder(
                  padding: const EdgeInsets.all(8),
                  itemCount: strategies.length,
                  itemBuilder: (context, index) =>
                      _card(context, strategies[index]),
                ),
        ),
        Padding(
          padding: const EdgeInsets.all(12),
          // Wrap puts the second button below when there is no room.
          child: Wrap(
            alignment: WrapAlignment.center,
            spacing: 8,
            runSpacing: 4,
            children: [
              FilledButton.icon(
                onPressed: () =>
                    Navigator.pushNamed(context, AppRoutes.strategy),
                icon: const Icon(Icons.add),
                label: Text(context.tr('New strategy')),
              ),
              OutlinedButton.icon(
                onPressed: () => scanStrategy(context),
                icon: const Icon(Icons.qr_code_scanner),
                label: Text(context.tr('Scan QR')),
              ),
            ],
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, StrategyConfig strategy) {
    return Card(
      child: ListTile(
        // Tap to edit: the saved strategy is passed to the form.
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.strategy,
          arguments: strategy,
        ),
        title: Text(strategy.name),
        subtitle: Text(describeStrategy(strategy)),
        trailing: Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            IconButton(
              icon: const Icon(Icons.qr_code),
              tooltip: context.tr('Share as QR code'),
              onPressed: () => showStrategyQr(context, strategy),
            ),
            IconButton(
              icon: const Icon(Icons.delete_outline),
              tooltip: context.tr('Delete'),
              onPressed: () => _confirmDelete(context, strategy),
            ),
          ],
        ),
      ),
    );
  }

  Future<void> _confirmDelete(
    BuildContext context,
    StrategyConfig strategy,
  ) async {
    final viewModel = context.read<ArchitectViewModel>();
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: Text(context.tr('Delete strategy?')),
        content: Text(context.tr('"{0}" will be removed.', [strategy.name])),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text(context.tr('Cancel')),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text(context.tr('Delete')),
          ),
        ],
      ),
    );
    if (confirmed == true) await viewModel.delete(strategy.id!);
  }
}
