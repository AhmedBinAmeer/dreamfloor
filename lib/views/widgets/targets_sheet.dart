import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/order_rejected.dart';
import '../../models/position.dart';
import '../../viewmodels/live_price_view_model.dart';
import '../../viewmodels/trading_view_model.dart';
import 'formatters.dart';

/// Sets the stop-loss and take-profit of a coin the user holds.
class TargetsSheet extends StatefulWidget {
  const TargetsSheet({super.key, required this.position});

  final Position position;

  @override
  State<TargetsSheet> createState() => _TargetsSheetState();
}

class _TargetsSheetState extends State<TargetsSheet> {
  late final _stop = TextEditingController(
    text: _text(widget.position.stopLoss),
  );
  late final _take = TextEditingController(
    text: _text(widget.position.takeProfit),
  );
  String? _error;
  bool _isBusy = false;

  static String _text(double? price) =>
      price == null ? '' : price.toStringAsFixed(priceDecimals(price));

  @override
  void dispose() {
    _stop.dispose();
    _take.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final price = context
        .read<LivePriceViewModel>()
        .latest(widget.position.symbol)
        ?.price;
    if (price == null ||
        !context.read<LivePriceViewModel>().isRecent(widget.position.symbol)) {
      setState(
        () => _error = context.tr('No recent price. Check your connection.'),
      );
      return;
    }
    // An empty box removes that target; text that is not a number is refused
    // by the engine (NaN).
    double? read(TextEditingController field) {
      final text = field.text.trim();
      return text.isEmpty ? null : double.tryParse(text) ?? double.nan;
    }

    final navigator = Navigator.of(context);
    final messenger = ScaffoldMessenger.of(context);
    setState(() => _isBusy = true);
    try {
      await context.read<TradingViewModel>().setTargets(
        widget.position.symbol,
        stopLoss: read(_stop),
        takeProfit: read(_take),
        marketPrice: price,
      );
      if (!mounted) return;
      navigator.pop();
      messenger.showSnackBar(
        SnackBar(content: Text(context.tr('Targets saved'))),
      );
    } on OrderRejected catch (e) {
      if (!mounted) return;
      setState(() {
        _isBusy = false;
        _error = e.message;
      });
    }
  }

  Widget _field(String key, String label, TextEditingController controller) {
    return TextField(
      key: Key(key),
      controller: controller,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      decoration: InputDecoration(labelText: label),
      onChanged: (_) => setState(() => _error = null),
    );
  }

  @override
  Widget build(BuildContext context) {
    final symbol = widget.position.symbol;
    final price = context.watch<LivePriceViewModel>().latest(symbol)?.price;

    return SingleChildScrollView(
      // viewInsets.bottom is the keyboard height, so it never hides the form.
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            context.tr('Protect your {0}', [coinName(symbol)]),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          if (price != null)
            Text(context.tr('Now {0} USDT', [formatPrice(price)])),
          _field('stop', context.tr('Stop-loss: sell if it falls to'), _stop),
          _field('take', context.tr('Take-profit: sell if it rises to'), _take),
          const SizedBox(height: 8),
          Text(
            context.tr(
              'Everything you hold is sold at the market price. Targets are watched only while Dreamfloor is open. Leave a box empty for no target.',
            ),
            style: TextStyle(
              color: context.colors.onSurfaceVariant,
              fontSize: 12,
            ),
          ),
          if (_error != null)
            Text(_error!, style: TextStyle(color: context.colors.error)),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: _isBusy ? null : _save,
            child: Text(context.tr('Save targets')),
          ),
        ],
      ),
    );
  }
}
