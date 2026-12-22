import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/position.dart';
import '../../viewmodels/trading_view_model.dart';
import 'animated_number.dart';
import 'formatters.dart';

/// The virtual wallet balance at the top of The Dream.
class BalanceHeader extends StatelessWidget {
  const BalanceHeader({super.key, required this.trading});

  final TradingViewModel trading;

  @override
  Widget build(BuildContext context) {
    final held = trading.wallet.balance - trading.availableBalance;

    return Card(
      color: context.colors.surfaceContainerHigh,
      child: Padding(
        padding: const EdgeInsets.all(16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Virtual balance',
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
            if (held > 0.005)
              Text('${formatMoney(held)} held for pending orders'),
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
    final side = order.side == OrderSide.buy ? 'Buy' : 'Sell';
    return Card(
      color: context.colors.surfaceContainer,
      child: ListTile(
        title: Text(
          '$side ${formatQuantity(order.quantity)} ${coinName(order.symbol)}',
        ),
        subtitle: Text('Limit ${formatPrice(order.price)} USDT'),
        trailing: TextButton(onPressed: onCancel, child: const Text('Cancel')),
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
      color: context.colors.surfaceContainer,
      child: ListTile(
        onTap: () => Navigator.pushNamed(
          context,
          AppRoutes.priceDetail,
          arguments: position.symbol,
        ),
        title: Text(
          '${formatQuantity(position.quantity)} ${coinName(position.symbol)}',
        ),
        subtitle: Text('Average ${formatPrice(position.averagePrice)}'),
        trailing: gain == null
            ? const Text('-')
            : Text(
                '${gain >= 0 ? '+' : ''}${formatMoney(gain)} USDT',
                style: TextStyle(
                  fontSize: 14,
                  color: gain >= 0
                      ? context.colors.primary
                      : context.colors.error,
                ),
              ),
      ),
    );
  }
}
