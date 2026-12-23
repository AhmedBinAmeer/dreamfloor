import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../engine/strategy_code.dart';
import '../../l10n/translations.dart';
import '../../models/strategy_config.dart';
import '../../viewmodels/architect_view_model.dart';
import 'strategy_summary.dart';

/// Scan, check, show what was found, and save only after a yes.
/// Used by The Architect and by the menu.
Future<void> scanStrategy(BuildContext context) async {
  final viewModel = context.read<ArchitectViewModel>();
  final messenger = ScaffoldMessenger.of(context);
  final code = await Navigator.pushNamed<String>(context, AppRoutes.scan);
  if (code == null || !context.mounted) return;

  final StrategyConfig scanned;
  try {
    scanned = decodeStrategy(code, DateTime.now());
  } on FormatException catch (e) {
    messenger.showSnackBar(SnackBar(content: Text(e.message)));
    return;
  }
  // A new strategy under a free name, so nothing saved is changed.
  final strategy = StrategyConfig(
    name: freeName(scanned.name, viewModel.strategies.map((s) => s.name)),
    type: scanned.type,
    params: scanned.params,
    createdAt: scanned.createdAt,
  );
  final confirmed = await showDialog<bool>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(context.tr('Save this strategy?')),
      content: Text('${strategy.name}\n${describeStrategy(strategy)}'),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context, false),
          child: Text(context.tr('Cancel')),
        ),
        FilledButton(
          onPressed: () => Navigator.pop(context, true),
          child: Text(context.tr('Save')),
        ),
      ],
    ),
  );
  if (confirmed != true) return;
  if (!context.mounted) return;
  final saved = context.tr('"{0}" saved', [strategy.name]);
  await viewModel.save(strategy);
  messenger.showSnackBar(SnackBar(content: Text(saved)));
}
