import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import '../../l10n/translations.dart';
import '../../models/leaderboard_entry.dart';
import 'formatters.dart';

/// The top three of the week on steps that grow up from the floor:
/// second on the left, first in the middle (tallest), third on the right.
class Podium extends StatelessWidget {
  const Podium({super.key, required this.top, this.ownUid});

  final List<LeaderboardEntry> top; // one to three, best first
  final String? ownUid;

  // Step height for first, second and third place.
  static const _heights = [120.0, 88.0, 64.0];

  @override
  Widget build(BuildContext context) {
    final still = MediaQuery.disableAnimationsOf(context);
    // Places in the order they stand: 2, 1, 3 (Row mirrors this in Urdu).
    final order = [1, 0, 2].where((i) => i < top.length).toList();
    final medals = [
      context.colors.secondary, // gold
      const Color(0xFFB8C1D9), // silver
      const Color(0xFFCD8C5A), // bronze
    ];
    return Row(
      crossAxisAlignment: CrossAxisAlignment.end,
      children: [
        for (final i in order)
          Expanded(
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: Space.xs),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CircleAvatar(
                    radius: i == 0 ? 22 : 18,
                    backgroundColor: medals[i],
                    child: Text(
                      '${i + 1}',
                      style: const TextStyle(
                        color: AppColors.midnight,
                        fontWeight: FontWeight.w600,
                      ),
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  Text(
                    top[i].uid == ownUid
                        ? context.tr('{0} (you)', [top[i].username])
                        : top[i].username,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(fontWeight: FontWeight.w500),
                  ),
                  Text(
                    context.ltr(formatPercent(top[i].returnPercent)),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: top[i].returnPercent >= 0
                          ? context.colors.primary
                          : context.colors.error,
                    ),
                  ),
                  const SizedBox(height: Space.xs),
                  // The step rises from 0 to its height; first place a bit
                  // later than the others, for a little suspense.
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: _heights[i]),
                    duration: still
                        ? Duration.zero
                        : Timing.slow + Timing.normal * (i == 0 ? 2 : 1),
                    curve: AppCurves.enter,
                    builder: (context, height, _) => Container(
                      height: height,
                      decoration: BoxDecoration(
                        borderRadius: const BorderRadius.vertical(
                          top: Radius.circular(Radii.sm),
                        ),
                        gradient: LinearGradient(
                          begin: Alignment.topCenter,
                          end: Alignment.bottomCenter,
                          colors: [
                            medals[i].withValues(alpha: 0.55),
                            medals[i].withValues(alpha: 0.08),
                          ],
                        ),
                        border: Border.all(
                          color: medals[i].withValues(alpha: 0.6),
                        ),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ),
      ],
    );
  }
}
