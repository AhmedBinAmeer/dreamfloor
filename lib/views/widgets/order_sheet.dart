import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/order.dart';
import '../../models/progress.dart';
import '../../models/order_rejected.dart';
import '../../services/haptics_service.dart';
import '../../viewmodels/connectivity_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/progress_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import 'formatters.dart';
import 'progress_messages.dart';

/// The Buy/Sell form, shown in a ModalBottomSheet.
class OrderSheet extends StatefulWidget {
  const OrderSheet({
    super.key,
    required this.symbol,
    required this.price,
    this.side = OrderSide.buy,
    this.amount,
  });

  final String symbol;
  final double price; // the price when the sheet was opened
  final OrderSide side; // which button was tapped
  final double? amount; // filled in by a voice order: USDT, or coins to sell

  @override
  State<OrderSheet> createState() => _OrderSheetState();
}

class _OrderSheetState extends State<OrderSheet> {
  final _formKey = GlobalKey<FormState>();
  final _amountController = TextEditingController();
  late final _limitController = TextEditingController(
    text: widget.price.toStringAsFixed(priceDecimals(widget.price)),
  );

  late OrderSide _side = widget.side;
  OrderType _type = OrderType.market;
  double _percent = 0; // slider position, 0 to 100
  bool _isBusy = false; // stops a second tap placing a second order
  String? _error;

  @override
  void initState() {
    super.initState();
    final amount = widget.amount;
    if (amount == null) return;
    _amountController.text = _isBuy
        ? amount.toStringAsFixed(2)
        : formatQuantity(amount);
    // Moves the slider to match.
    final maximum = _maximum(context.read<TradingViewModel>());
    final percent = maximum > 0 ? amount / maximum * 100 : 0.0;
    _percent = percent.clamp(0, 100).toDouble();
  }

  @override
  void dispose() {
    _amountController.dispose();
    _limitController.dispose();
    super.dispose();
  }

  bool get _isBuy => _side == OrderSide.buy;
  double? get _amount => double.tryParse(_amountController.text.trim());
  double? get _limit => double.tryParse(_limitController.text.trim());

  /// Most that can be entered: USDT when buying, coins when selling.
  double _maximum(TradingViewModel trading) => _isBuy
      ? trading.availableBalance
      : trading.availableQuantity(widget.symbol);

  /// The live price, or the opening one if none has arrived.
  double get _marketPrice =>
      context.read<LivePriceViewModel>().latest(widget.symbol)?.price ??
      widget.price;

  /// Asks the ViewModel what the typed values would mean.
  OrderPreview _preview(TradingViewModel trading) => trading.preview(
    side: _side,
    type: _type,
    amount: _amount ?? 0,
    marketPrice: _marketPrice,
    limitPrice: _limit,
  );

  void _onSlider(double percent, double maximum) {
    // Round down, so 100% is never more than what is available.
    final places = _isBuy ? 100 : 100000000;
    final value = (maximum * percent / 100 * places).floor() / places;
    setState(() {
      _percent = percent;
      _error = null;
      _amountController.text = _isBuy
          ? value.toStringAsFixed(2)
          : formatQuantity(value);
    });
  }

  void _onTyped(double maximum) {
    setState(() {
      final percent = maximum > 0 ? (_amount ?? 0) / maximum * 100 : 0.0;
      _percent = percent.isFinite ? percent.clamp(0, 100).toDouble() : 0;
      _error = null;
    });
  }

  /// Switching between buy and sell changes what the amount means.
  void _changeSide(OrderSide side) {
    setState(() {
      _side = side;
      _percent = 0;
      _error = null;
      _amountController.clear();
    });
  }

  String? _validateAmount(double maximum) {
    final amount = _amount;
    if (amount == null || !amount.isFinite || amount <= 0) {
      return 'Enter a number above zero';
    }
    if (amount > maximum + 0.0000001) {
      return _isBuy ? 'More than your balance' : 'More than you own';
    }
    return null;
  }

  String? _validateLimit(String? text) {
    final limit = _limit;
    if (limit == null || !limit.isFinite || limit <= 0) {
      return 'Enter a price above zero';
    }
    return null;
  }

  /// The price line of the confirmation dialog.
  String _priceLine(OrderPreview preview, double? limit) {
    final price = '${formatPrice(preview.price)} USDT';
    if (limit == null) return 'Market price about $price';
    // A limit that is already met trades at once, at the current price.
    return preview.fillsNow
        ? 'Limit already met: fills now at $price'
        : 'Waits for limit price $price';
  }

  Future<void> _submit() async {
    if (_isBusy || !_formKey.currentState!.validate()) return;
    final trading = context.read<TradingViewModel>();
    final coin = coinName(widget.symbol);
    final preview = _preview(trading);
    final limit = _type == OrderType.limit ? _limit : null;

    setState(() => _isBusy = true);
    // await waits here until the user closes the dialog.
    final confirmed = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        title: const Text('Confirm order'),
        content: Text(
          '${_isBuy ? 'Buy' : 'Sell'} about '
          '${formatQuantity(preview.quantity)} $coin\n'
          '${_priceLine(preview, limit)}\n'
          'Fee ${formatMoney(preview.fee)} USDT',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Cancel'),
          ),
          FilledButton(
            onPressed: () => Navigator.pop(context, true),
            child: const Text('Confirm'),
          ),
        ],
      ),
    );
    if (!mounted) return;
    if (confirmed != true) {
      setState(() => _isBusy = false);
      return;
    }
    if (context.read<ConnectivityViewModel>().isOffline ||
        !context.read<LivePriceViewModel>().isRecent(widget.symbol)) {
      setState(() {
        _isBusy = false;
        _error = 'No recent price. Check your connection and try again.';
      });
      return;
    }
    // The price may have moved while the dialog was open, so work the
    // order out again. A buy still spends only the typed amount.
    final latest = _preview(trading);

    // Take these now: this sheet is gone after Navigator.pop.
    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    final progress = context.read<ProgressViewModel>();
    try {
      final order = await trading.placeOrder(
        symbol: widget.symbol,
        side: _side,
        type: _type,
        quantity: latest.quantity,
        marketPrice: _marketPrice,
        limitPrice: limit,
      );
      if (!mounted) return;
      if (order.status == OrderStatus.filled) HapticsService.orderFilled();
      navigator.pop(); // close the sheet
      final verb = order.side == OrderSide.buy ? 'Bought' : 'Sold';
      messenger.showSnackBar(
        SnackBar(
          content: Text(
            order.status == OrderStatus.filled
                ? '$verb ${formatQuantity(order.quantity)} $coin'
                : 'Limit order saved. It is waiting for your price.',
          ),
        ),
      );
      if (order.status == OrderStatus.filled) {
        showProgressMessages(
          messenger,
          await progress.record(ActivityType.trade),
        );
      }
    } catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = e is OrderRejected ? e.message : 'Could not save the order.';
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final trading = context.watch<TradingViewModel>();
    context.watch<LivePriceViewModel>(); // rebuild as the price moves
    final coin = coinName(widget.symbol);
    final maximum = _maximum(trading);
    final preview = _preview(trading);

    return SingleChildScrollView(
      // viewInsets.bottom is the keyboard height, so it never hides the form.
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Form(
        key: _formKey,
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Text(
              '$coin at ${formatPrice(_marketPrice)} USDT',
              style: Theme.of(context).textTheme.titleLarge,
            ),
            // A RadioGroup holds the selected value of its Radio buttons.
            RadioGroup<OrderSide>(
              groupValue: _side,
              onChanged: (side) => _changeSide(side!),
              child: const Row(
                children: [
                  Expanded(
                    child: RadioListTile(
                      value: OrderSide.buy,
                      title: Text('Buy'),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile(
                      value: OrderSide.sell,
                      title: Text('Sell'),
                    ),
                  ),
                ],
              ),
            ),
            RadioGroup<OrderType>(
              groupValue: _type,
              onChanged: (type) => setState(() => _type = type!),
              child: const Row(
                children: [
                  Expanded(
                    child: RadioListTile(
                      value: OrderType.market,
                      title: Text('Market'),
                    ),
                  ),
                  Expanded(
                    child: RadioListTile(
                      value: OrderType.limit,
                      title: Text('Limit'),
                    ),
                  ),
                ],
              ),
            ),
            if (_type == OrderType.limit)
              TextFormField(
                key: const Key('limit'),
                controller: _limitController,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: const InputDecoration(
                  labelText: 'Limit price (USDT)',
                ),
                validator: _validateLimit,
                onChanged: (_) => setState(() => _error = null),
              ),
            TextFormField(
              key: const Key('amount'),
              controller: _amountController,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              decoration: InputDecoration(
                labelText: _isBuy ? 'Amount (USDT)' : 'Amount ($coin)',
                helperText: _isBuy
                    ? 'Available: ${formatMoney(maximum)} USDT'
                    : 'Available: ${formatQuantity(maximum)} $coin',
              ),
              validator: (_) => _validateAmount(maximum),
              onChanged: (_) => _onTyped(maximum),
            ),
            Slider(
              value: _percent,
              max: 100,
              divisions: 20, // steps of 5%
              label: '${_percent.round()}%',
              semanticFormatterCallback: (value) =>
                  '${value.round()} percent of available',
              onChanged: maximum > 0
                  ? (value) => _onSlider(value, maximum)
                  : null,
            ),
            // Live preview, rebuilt on every change.
            Text('Quantity: ${formatQuantity(preview.quantity)} $coin'),
            Text('Fee (0.1%): ${formatMoney(preview.fee)} USDT'),
            Text(
              '${_isBuy ? 'You pay' : 'You receive'}: '
              '${formatMoney(preview.total)} USDT',
            ),
            if (_error != null)
              Text(_error!, style: TextStyle(color: context.colors.error)),
            const SizedBox(height: 12),
            FilledButton(
              onPressed: _isBusy ? null : _submit,
              child: const Text('Review order'),
            ),
            const SizedBox(height: 8),
            Text(
              'Virtual money only. Not financial advice.',
              textAlign: TextAlign.center,
              style: TextStyle(
                color: context.colors.onSurfaceVariant,
                fontSize: 12,
              ),
            ),
          ],
        ),
      ),
    );
  }
}
