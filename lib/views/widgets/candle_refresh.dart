import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';
import '../../app/theme.dart';
import 'candle_loader.dart';

/// Pull-to-refresh that shows the CandleLoader instead of a spinning circle.
/// Flutter still detects the pull; only the indicator is our own.
class CandleRefresh extends StatefulWidget {
  const CandleRefresh({
    super.key,
    required this.onRefresh,
    required this.child,
  });

  final Future<void> Function() onRefresh;
  final Widget child; // a scrollable

  @override
  State<CandleRefresh> createState() => _CandleRefreshState();
}

class _CandleRefreshState extends State<CandleRefresh> {
  bool _visible = false;

  void _onStatus(RefreshIndicatorStatus? status) {
    final visible = switch (status) {
      RefreshIndicatorStatus.drag ||
      RefreshIndicatorStatus.armed ||
      RefreshIndicatorStatus.snap ||
      RefreshIndicatorStatus.refresh => true,
      _ => false, // done, cancelled or idle
    };
    if (mounted && visible != _visible) setState(() => _visible = visible);
  }

  @override
  Widget build(BuildContext context) {
    return Stack(
      children: [
        RefreshIndicator.noSpinner(
          onRefresh: widget.onRefresh,
          onStatusChange: _onStatus,
          child: widget.child,
        ),
        Positioned(
          top: Space.sm,
          left: 0,
          right: 0,
          // Touches pass through to the list underneath.
          child: IgnorePointer(
            child: Center(
              child: AnimatedSwitcher(
                duration: Timing.fast,
                child: _visible
                    ? DecoratedBox(
                        decoration: BoxDecoration(
                          color: context.colors.surfaceContainer,
                          shape: BoxShape.circle,
                        ),
                        child: const Padding(
                          padding: EdgeInsets.all(Space.sm),
                          child: CandleLoader.medium(),
                        ),
                      )
                    : const SizedBox.shrink(),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
