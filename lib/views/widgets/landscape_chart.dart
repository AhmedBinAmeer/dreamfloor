import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/translations.dart';
import '../../viewmodels/price_detail_view_model.dart';
import 'formatters.dart';
import 'price_chart.dart';
import 'skeleton.dart';

/// The chart filling the whole screen, shown when the phone is turned
/// sideways. The system bars hide until the phone is upright again.
class LandscapeChart extends StatefulWidget {
  const LandscapeChart({super.key, required this.viewModel});

  final PriceDetailViewModel viewModel;

  @override
  State<LandscapeChart> createState() => _LandscapeChartState();
}

class _LandscapeChartState extends State<LandscapeChart> {
  @override
  void initState() {
    super.initState();
    // "Immersive": a swipe from the edge brings the bars back for a moment.
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.immersiveSticky);
  }

  @override
  void dispose() {
    SystemChrome.setEnabledSystemUIMode(SystemUiMode.edgeToEdge);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final viewModel = widget.viewModel;
    final ticker = viewModel.ticker;
    final intervals = PriceDetailViewModel.intervals.keys.toList();

    return Scaffold(
      body: SafeArea(
        child: Column(
          children: [
            Row(
              children: [
                const BackButton(),
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: AlignmentDirectional.centerStart,
                    child: Text(
                      '${coinName(viewModel.symbol)} / USDT'
                      '${ticker == null ? '' : '   ${formatPrice(ticker.price)}'}',
                      style: Theme.of(context).textTheme.titleLarge,
                    ),
                  ),
                ),
                const SizedBox(width: 8),
                ToggleButtons(
                  isSelected: [
                    for (final i in intervals) i == viewModel.interval,
                  ],
                  onPressed: (index) => viewModel.setInterval(intervals[index]),
                  borderRadius: BorderRadius.circular(8),
                  children: [for (final i in intervals) Text(i)],
                ),
                const SizedBox(width: 8),
              ],
            ),
            Expanded(
              child: Padding(
                padding: const EdgeInsets.fromLTRB(8, 4, 0, 4),
                child: viewModel.candles.isNotEmpty
                    ? PriceChart(
                        key: ValueKey(viewModel.interval),
                        candles: viewModel.candles,
                      )
                    : viewModel.isLoading
                    ? const Skeleton(child: SkeletonBox(height: 400))
                    : Center(
                        child: Text(
                          context.tr('No saved chart for this timeframe.'),
                        ),
                      ),
              ),
            ),
          ],
        ),
      ),
    );
  }
}
