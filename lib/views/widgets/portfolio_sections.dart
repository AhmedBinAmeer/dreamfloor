import 'package:flutter/material.dart';

import '../../app/routes.dart';
import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/position.dart';
import '../../viewmodels/trading_view_model.dart';
import 'animated_number.dart';
import 'formatters.dart';
import 'rupee_text.dart';
import 'targets_sheet.dart';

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
            RupeeText(usdt: trading.wallet.balance),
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
        subtitle: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text('Average ${formatPrice(position.averagePrice)}'),
            if (position.stopLoss != null)
              Text('Stop ${formatPrice(position.stopLoss!)}'),
            if (position.takeProfit != null)
              Text('Target ${formatPrice(position.takeProfit!)}'),
            Text(
              gain == null
                  ? 'P&L -'
                  : 'P&L ${gain >= 0 ? '+' : ''}${formatMoney(gain)} USDT',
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
          tooltip: 'Stop-loss and take-profit',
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
