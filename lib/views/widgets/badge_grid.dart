import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../models/progress.dart';

/// One icon per badge, used by Profile and Progress.
const badgeIcons = {
  Achievement.firstTrade: Icons.swap_horiz,
  Achievement.profitableBacktest: Icons.trending_up,
  Achievement.survivedDrawdown: Icons.shield,
  Achievement.weekStreak: Icons.local_fire_department,
  Achievement.scholar: Icons.school,
};

/// Every badge in a grid: earned ones glow gold, locked ones are dimmed.
class BadgeGrid extends StatelessWidget {
  const BadgeGrid({super.key, required this.earned});

  final Set<Achievement> earned;

  @override
  Widget build(BuildContext context) {
    // Three columns on a phone, fewer if the text is very large.
    final columns = MediaQuery.textScalerOf(context).scale(10) > 15 ? 2 : 3;
    return LayoutBuilder(
      builder: (context, constraints) {
        final width =
            (constraints.maxWidth - Space.sm * (columns - 1)) / columns;
        return Wrap(
          spacing: Space.sm,
          runSpacing: Space.sm,
          children: [
            for (final badge in Achievement.values)
              SizedBox(
                width: width,
                child: _Badge(badge: badge, earned: earned.contains(badge)),
              ),
          ],
        );
      },
    );
  }
}

class _Badge extends StatelessWidget {
  const _Badge({required this.badge, required this.earned});

  final Achievement badge;
  final bool earned;

  @override
  Widget build(BuildContext context) {
    final gold = context.colors.secondary;
    return Semantics(
      label:
          '${badge.title}. ${earned ? context.tr('Earned') : context.tr('Locked')}',
      child: ExcludeSemantics(
        child: Tooltip(
          message: badge.description,
          // Locked badges are see-through, so they look switched off.
          child: Opacity(
            opacity: earned ? 1 : 0.45,
            child: Card(
              child: Padding(
                padding: const EdgeInsets.all(Space.md),
                child: Column(
                  children: [
                    Container(
                      width: 48,
                      height: 48,
                      decoration: BoxDecoration(
                        shape: BoxShape.circle,
                        color: earned
                            ? gold.withValues(alpha: 0.18)
                            : Colors.transparent,
                        border: Border.all(
                          color: earned
                              ? gold
                              : context.colors.onSurfaceVariant,
                        ),
                        // The glow: a soft gold light around earned badges.
                        boxShadow: [
                          if (earned)
                            BoxShadow(
                              color: gold.withValues(alpha: 0.5),
                              blurRadius: 16,
                            ),
                        ],
                      ),
                      child: Icon(
                        earned ? badgeIcons[badge] : Icons.lock_outline,
                        color: earned ? gold : context.colors.onSurfaceVariant,
                      ),
                    ),
                    const SizedBox(height: Space.sm),
                    Text(
                      badge.title,
                      textAlign: TextAlign.center,
                      maxLines: 2,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 12,
                        fontWeight: FontWeight.w500,
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
