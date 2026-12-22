import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/progress.dart';
import '../../viewmodels/progress_view_model.dart';

/// Level, daily challenge and badges. Opened from the Drawer.
class ProgressScreen extends StatelessWidget {
  const ProgressScreen({super.key});

  static const _icons = {
    Achievement.firstTrade: Icons.swap_horiz,
    Achievement.profitableBacktest: Icons.trending_up,
    Achievement.survivedDrawdown: Icons.shield,
    Achievement.weekStreak: Icons.local_fire_department,
    Achievement.scholar: Icons.school,
  };

  @override
  Widget build(BuildContext context) {
    final viewModel = context.watch<ProgressViewModel>();
    final progress = viewModel.progress;
    final titles = Theme.of(context).textTheme;
    final streak = viewModel.streak;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Progress'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    context.tr('Level {0}', [progress.level]),
                    style: titles.headlineSmall,
                  ),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress.xpIntoLevel / Progress.xpPerLevel,
                    color: context.colors.secondary,
                    // The unfilled part must not look like the filled one.
                    backgroundColor: context.colors.secondary.withValues(
                      alpha: 0.2,
                    ),
                    semanticsLabel: context.tr('Progress to the next level'),
                  ),
                  const SizedBox(height: 8),
                  Text(
                    context.tr('{0} XP, {1} to level {2}', [
                      progress.xp,
                      Progress.xpPerLevel - progress.xpIntoLevel,
                      progress.level + 1,
                    ]),
                  ),
                ],
              ),
            ),
          ),
          Card(
            child: ListTile(
              leading: Icon(
                viewModel.challengeDone
                    ? Icons.check_circle
                    : Icons.radio_button_unchecked,
                color: context.colors.primary,
              ),
              title: Text(viewModel.challenge),
              subtitle: Text(
                context.tr(
                  switch ((viewModel.challengeDone, streak == 1)) {
                    (true, true) => 'Done for today\nStreak: {0} day',
                    (true, false) => 'Done for today\nStreak: {0} days',
                    (false, true) => "Today's challenge\nStreak: {0} day",
                    (false, false) => "Today's challenge\nStreak: {0} days",
                  },
                  [streak],
                ),
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            context.tr('Badges ({0} of {1})', [
              progress.badges.length,
              Achievement.values.length,
            ]),
            style: titles.titleMedium,
          ),
          for (final badge in Achievement.values)
            _badge(context, badge, progress.badges.contains(badge)),
        ],
      ),
    );
  }

  Widget _badge(BuildContext context, Achievement badge, bool earned) {
    final colour = earned
        ? context.colors.secondary
        : context.colors.onSurfaceVariant;
    return Card(
      child: ListTile(
        leading: Icon(_icons[badge], color: colour),
        title: Text(badge.title),
        subtitle: Text(badge.description),
        trailing: Icon(
          earned ? Icons.verified : Icons.lock_outline,
          color: colour,
          semanticLabel: earned ? context.tr('Earned') : context.tr('Locked'),
        ),
      ),
    );
  }
}
