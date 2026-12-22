import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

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
      appBar: AppBar(title: const Text('Progress')),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Card(
            child: Padding(
              padding: const EdgeInsets.all(16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Level ${progress.level}', style: titles.headlineSmall),
                  const SizedBox(height: 8),
                  LinearProgressIndicator(
                    value: progress.xpIntoLevel / Progress.xpPerLevel,
                    color: context.colors.secondary,
                    // The unfilled part must not look like the filled one.
                    backgroundColor: context.colors.secondary.withValues(
                      alpha: 0.2,
                    ),
                    semanticsLabel: 'Progress to the next level',
                  ),
                  const SizedBox(height: 8),
                  Text(
                    '${progress.xp} XP, '
                    '${Progress.xpPerLevel - progress.xpIntoLevel} '
                    'to level ${progress.level + 1}',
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
                '${viewModel.challengeDone ? 'Done for today' : "Today's challenge"}'
                '\nStreak: $streak ${streak == 1 ? 'day' : 'days'}',
              ),
              isThreeLine: true,
            ),
          ),
          const SizedBox(height: 8),
          Text(
            'Badges (${progress.badges.length} of ${Achievement.values.length})',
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
          semanticLabel: earned ? 'Earned' : 'Locked',
        ),
      ),
    );
  }
}
