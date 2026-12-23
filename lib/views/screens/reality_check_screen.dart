import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/portfolio_summary.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import '../../viewmodels/watchlist_view_model.dart';
import '../widgets/glass.dart';
import '../widgets/allocation_donut.dart';
import '../widgets/animated_number.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';
import '../widgets/journal_section.dart';
import '../widgets/rupee_text.dart';

/// Reality Check tab: portfolio value, allocation and trade history.
/// Has no Scaffold because HomeScreen provides it.
class RealityCheckScreen extends StatelessWidget {
  const RealityCheckScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final trading = context.watch<TradingViewModel>();
    final live = context.watch<LivePriceViewModel>();
    final watchlist = context.watch<WatchlistViewModel>();

    // The fetched or cached price, replaced by a live one when there is one.
    final prices = {for (final t in watchlist.tickers) t.symbol: t.price};
    for (final position in trading.positions) {
      final ticker = live.latest(position.symbol);
      if (ticker != null) prices[position.symbol] = ticker.price;
    }
    final summary = PortfolioSummary(trading.wallet, trading.positions, prices);

    return ListView(
      padding: const EdgeInsets.all(12),
      children: [
        _totals(context, summary),
        const SizedBox(height: 8),
        // Glass tiles whose numbers count up when the tab opens.
        StatTiles(
          tiles: [
            for (final (label, value) in [
              (context.tr('Cash'), summary.cash),
              (context.tr('In coins'), summary.total - summary.cash),
              (context.tr('Profit'), summary.profit),
            ])
              StatTile(
                label: label,
                value: AnimatedNumber(
                  value: value,
                  countUp: true,
                  format: formatMoney,
                ),
              ),
          ],
        ),
        _heading(context.tr('Allocation')),
        _allocation(context, summary),
        _heading(context.tr('Trade history')),
        _history(context, trading.history),
        _heading(context.tr('Trade journal')),
        JournalSection(orders: trading.history),
      ],
    );
  }

  Widget _heading(String text) => Padding(
    padding: const EdgeInsets.fromLTRB(4, 16, 4, 8),
    child: Text(text, style: const TextStyle(fontWeight: FontWeight.w600)),
  );

  Widget _totals(BuildContext context, PortfolioSummary summary) {
    final gain = summary.profit >= 0;
    // The one blurred card on Reality Check.
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Total portfolio value'),
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
            AnimatedNumber(
              value: summary.total,
              countUp: true,
              format: (value) => '${formatMoney(value)} USDT',
              style: const TextStyle(fontSize: 26, fontWeight: FontWeight.w600),
            ),
            RupeeText(usdt: summary.total),
            Text(
              context.tr('Total P&L {0} ({1})', [
                '${gain ? '+' : ''}${formatMoney(summary.profit)}',
                formatPercent(summary.profitPercent),
              ]),
              style: TextStyle(
                color: gain ? context.colors.primary : context.colors.error,
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// A doughnut of cash and each coin, with a legend giving the numbers.
  Widget _allocation(BuildContext context, PortfolioSummary summary) {
    // Not teal or coral: those mean profit and loss elsewhere.
    const coinColours = [
      Color(0xFF6C8CFF),
      Color(0xFFB388FF),
      Color(0xFF4FC3F7),
      Color(0xFFF48FB1),
      Color(0xFFA1887F),
    ];
    final slices = <(String, double, Color)>[
      (context.tr('Cash'), summary.cash, AppColors.profitGold),
    ];
    var next = 0;
    summary.holdings.forEach((symbol, value) {
      slices.add((
        coinName(symbol),
        value,
        coinColours[next++ % coinColours.length],
      ));
    });

    return Column(
      children: [
        SizedBox(
          height: 200,
          child: summary.total <= 0
              ? Center(child: Text(context.tr('Nothing to show.')))
              // The legend below says the same in words.
              : ExcludeSemantics(
                  child: Center(
                    child: AllocationDonut(
                      slices: [
                        for (final (_, value, colour) in slices)
                          (value, colour),
                      ],
                    ),
                  ),
                ),
        ),
        for (final (name, value, colour) in slices)
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 6),
            child: Row(
              children: [
                Icon(Icons.square, color: colour),
                const SizedBox(width: 16),
                Expanded(child: Text(name)),
                // scaleDown shrinks the numbers instead of overflowing when
                // the phone uses a large font size.
                Flexible(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      '${formatMoney(value)}  '
                      '(${(summary.total <= 0 ? 0 : value / summary.total * 100).toStringAsFixed(1)}%)',
                    ),
                  ),
                ),
              ],
            ),
          ),
      ],
    );
  }

  Widget _history(BuildContext context, List<Order> orders) {
    if (orders.isEmpty) {
      return EmptyState(
        icon: Icons.receipt_long,
        message: context.tr('No trades yet.'),
      );
    }
    // A wide table scrolls sideways.
    return SingleChildScrollView(
      scrollDirection: Axis.horizontal,
      child: DataTable(
        showCheckboxColumn: false, // tapping a row opens its journal note
        columnSpacing: 14,
        horizontalMargin: 12,
        headingTextStyle: const TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
        ),
        dataTextStyle: const TextStyle(fontSize: 13),
        columns: [
          DataColumn(label: Text(context.tr('Date'))),
          DataColumn(label: Text(context.tr('Coin'))),
          DataColumn(label: Text(context.tr('Side'))),
          DataColumn(label: Text(context.tr('Quantity')), numeric: true),
          DataColumn(label: Text(context.tr('Price')), numeric: true),
          DataColumn(label: Text(context.tr('Total')), numeric: true),
        ],
        rows: [
          for (final order in orders)
            DataRow(
              onSelectChanged: (_) => openJournal(context, order),
              cells: [
                DataCell(Text(formatDate(order.createdAt))),
                DataCell(Text(coinName(order.symbol))),
                DataCell(
                  Text(
                    order.side == OrderSide.buy
                        ? context.tr('Buy')
                        : context.tr('Sell'),
                    style: TextStyle(
                      color: order.side == OrderSide.buy
                          ? context.colors.primary
                          : context.colors.error,
                    ),
                  ),
                ),
                DataCell(
                  Text(
                    formatQuantity(
                      double.parse(order.quantity.toStringAsFixed(4)),
                    ),
                  ),
                ),
                DataCell(Text(formatPrice(order.price))),
                DataCell(Text(formatMoney(order.total))),
              ],
            ),
        ],
      ),
    );
  }
}
