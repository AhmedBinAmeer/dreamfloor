import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../widgets/candle_loader.dart';
import '../widgets/candle_refresh.dart';
import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/leaderboard_entry.dart';
import '../../viewmodels/leaderboard_view_model.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';

/// This week's returns of everyone who joined.
class LeaderboardScreen extends StatefulWidget {
  const LeaderboardScreen({super.key});

  @override
  State<LeaderboardScreen> createState() => _LeaderboardScreenState();
}

class _LeaderboardScreenState extends State<LeaderboardScreen> {
  @override
  void initState() {
    super.initState();
    final viewModel = context.read<LeaderboardViewModel>();
    // After the first frame, because loading notifies listeners.
    WidgetsBinding.instance.addPostFrameCallback((_) => viewModel.refresh());
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<LeaderboardViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Leaderboard'))),
      body: CandleRefresh(
        onRefresh: viewModel.refresh,
        child: ListView(
          physics: const AlwaysScrollableScrollPhysics(),
          padding: const EdgeInsets.all(12),
          children: [
            Text(
              context.tr(
                'Return this week on virtual money. A new week starts every Monday (UTC).',
              ),
            ),
            const SizedBox(height: 8),
            if (viewModel.isBusy) const Center(child: CandleLoader.medium()),
            if (viewModel.error != null)
              Text(
                viewModel.error!,
                style: TextStyle(color: context.colors.error),
              ),
            if (!viewModel.isJoined) ...[
              Text(
                context.tr(
                  'Joining shows your username and weekly percentage to other users. Your email and balance are never shown.',
                ),
              ),
              const SizedBox(height: 8),
              FilledButton(
                onPressed: viewModel.isBusy ? null : viewModel.join,
                child: Text(context.tr('Join the leaderboard')),
              ),
            ],
            // Not after an error: then the list was never read.
            if (viewModel.entries.isEmpty &&
                !viewModel.isBusy &&
                viewModel.error == null)
              EmptyState(
                icon: Icons.leaderboard_outlined,
                message: context.tr("Nobody is on this week's list yet."),
              ),
            for (var i = 0; i < viewModel.entries.length; i++)
              _row(context, i + 1, viewModel.entries[i], viewModel.uid),
          ],
        ),
      ),
    );
  }

  Widget _row(
    BuildContext context,
    int rank,
    LeaderboardEntry entry,
    String? ownUid,
  ) {
    final mine = entry.uid == ownUid;
    final up = entry.returnPercent >= 0;
    return Card(
      color: mine ? context.colors.surfaceContainerHigh : null,
      child: ListTile(
        leading: CircleAvatar(child: Text('$rank')),
        title: Text(
          mine ? context.tr('{0} (you)', [entry.username]) : entry.username,
        ),
        trailing: Text(
          context.ltr(formatPercent(entry.returnPercent)),
          style: TextStyle(
            fontWeight: FontWeight.w600,
            color: up ? context.colors.primary : context.colors.error,
          ),
        ),
      ),
    );
  }
}
