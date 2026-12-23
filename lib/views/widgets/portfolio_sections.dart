import 'package:flutter/material.dart';

import '../../app/design_tokens.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/position.dart';
import '../../viewmodels/trading_view_model.dart';
import 'animated_number.dart';
import 'formatters.dart';
import 'glass.dart';
import 'rupee_text.dart';
import 'targets_sheet.dart';
import 'sparkline.dart';

/// The virtual wallet balance at the top of The Dream.
class BalanceHeader extends StatelessWidget {
  const BalanceHeader({
    super.key,
    required this.trading,
    this.today = 0,
    this.history = const [],
  });

  final TradingViewModel trading;
  final double today; // what the coins held did in the last 24 hours
  final List<double> history; // portfolio value over the last 24 hours

  @override
  Widget build(BuildContext context) {
    final held = trading.wallet.balance - trading.availableBalance;

    // The one blurred card on The Dream.
    return GlassCard(
      padding: EdgeInsets.zero,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Virtual balance'),
              style: TextStyle(color: context.colors.onSurfaceVariant),
            ),
            AnimatedNumber(
              value: trading.wallet.balance,
              format: (value) => '${formatMoney(value)} USDT',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w600,
                color: context.colors.secondary,
              ),
            ),
            RupeeText(usdt: trading.wallet.balance),
            // Only with coins held: cash alone does not move.
            if (trading.positions.isNotEmpty) ...[
              const SizedBox(height: Space.sm),
              Row(
                children: [
                  Text(
                    context.tr('Today'),
                    style: TextStyle(color: context.colors.onSurfaceVariant),
                  ),
                  const SizedBox(width: Space.sm),
                  Text(
                    context.ltr(
                      '${today >= 0 ? '+' : '-'}${formatMoney(today.abs())} USDT',
                    ),
                    style: TextStyle(
                      fontWeight: FontWeight.w600,
                      color: today >= 0
                          ? context.colors.primary
                          : context.colors.error,
                    ),
                  ),
                  const SizedBox(width: Space.md),
                  Expanded(child: Sparkline(values: history, height: 32)),
                ],
              ),
            ],
            if (held > 0.005)
              Text(
                context.tr('{0} held for pending orders', [formatMoney(held)]),
              ),
          ],
        ),
      ),
    );
  }
}

/// A limit order that has not been filled yet.
class PendingOrderCard extends StatelessWidget {
  const PendingOrderCard({
    super.key,
    required this.order,
    required this.onCancel,
  });

  final Order order;
  final VoidCallback onCancel;

  @override
  Widget build(BuildContext context) {
    final side = order.side == OrderSide.buy
        ? context.tr('Buy')
        : context.tr('Sell');
    return Card(
      child: ListTile(
        title: Text(
          '$side ${context.ltr('${formatQuantity(order.quantity)} ${coinName(order.symbol)}')}',
        ),
        subtitle: Text(
          context.tr('Limit {0} USDT', [formatPrice(order.price)]),
        ),
        trailing: TextButton(
          onPressed: onCancel,
          child: Text(context.tr('Cancel')),
        ),
      ),
    );
  }
}

/// A coin the user owns, with its unrealised profit or loss.
class PositionCard extends StatelessWidget {
  const PositionCard({super.key, required this.position, required this.pnl});

  final Position position;
  final double? pnl; // null while there is no price for this coin

  @override
  Widget build(BuildContext context) {
    final gain = pnl;
    return Card(
      child: ListTile(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.priceDetail,
          arguments: position.symbol,
        ),
        title: Text(
          context.ltr(
            '${formatQuantity(position.quantity)} ${coinName(position.symbol)}',
          ),
        ),
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              context.tr('Average {0}', [formatPrice(position.averagePrice)]),
            ),
            if (position.stopLoss != null)
              Text(context.tr('Stop {0}', [formatPrice(position.stopLoss!)])),
            if (position.takeProfit != null)
              Text(
                context.tr('Target {0}', [formatPrice(position.takeProfit!)]),
              ),
            Text(
              gain == null
                  ? 'P&L -'
                  : context.tr('P&L {0} USDT', [
                      '${gain >= 0 ? '+' : ''}${formatMoney(gain)}',
                    ]),
              style: TextStyle(
                color: gain == null
                    ? null
                    : gain >= 0
                    ? context.colors.primary
                    : context.colors.error,
              ),
            ),
          ],
        ),
        trailing: IconButton(
          tooltip: context.tr('Stop-loss and take-profit'),
          icon: const Icon(Icons.shield_outlined),
          onPressed: () => showModalBottomSheet<void>(
            context: context,
            isScrollControlled: true,
            useSafeArea: true,
            builder: (context) => TargetsSheet(position: position),
          ),
        ),
      ),
    );
  }
}
