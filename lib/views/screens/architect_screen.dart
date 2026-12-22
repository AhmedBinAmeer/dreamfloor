import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/strategy_config.dart';
import '../../viewmodels/architect_view_model.dart';
import '../widgets/empty_state.dart';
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
              ? const Center(
                  child: SingleChildScrollView(
                    child: EmptyState(
                      icon: Icons.architecture,
                      message: 'No strategies yet. Design your first one.',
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
          child: SizedBox(
            width: double.infinity,
            child: FilledButton.icon(
              onPressed: () => Navigator.pushNamed(context, AppRoutes.strategy),
              icon: const Icon(Icons.add),
              label: const Text('New strategy'),
            ),
          ),
        ),
      ],
    );
  }

  Widget _card(BuildContext context, StrategyConfig strategy) {
    return Card(
      color: context.colors.surfaceContainer,
      child: ListTile(
        // Tap to edit: the saved strategy is passed to the form.
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.strategy,
          arguments: strategy,
        ),
        title: Text(strategy.name),
        subtitle: Text(describeStrategy(strategy)),
        trailing: IconButton(
          icon: const Icon(Icons.delete_outline),
          tooltip: 'Delete',
          onPressed: () => _confirmDelete(context, strategy),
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
        title: const Text('Delete strategy?'),
        content: Text('"${strategy.name}" will be removed.'),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Delete'),
          ),
        ],
      ),
    );
    if (confirmed == true) await viewModel.delete(strategy.id!);
  }
}
