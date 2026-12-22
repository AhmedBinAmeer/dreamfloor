import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../repositories/market_repository.dart';
import '../../viewmodels/alert_view_model.dart';
import '../../viewmodels/live_price_view_model.dart';
import 'formatters.dart';

/// The form for a new alert, shown in a bottom sheet.
class AlertSheet extends StatefulWidget {
  const AlertSheet({super.key});

  @override
  State<AlertSheet> createState() => _AlertSheetState();
}

class _AlertSheetState extends State<AlertSheet> {
  final _formKey = GlobalKey<FormState>();
  final _price = TextEditingController();
  String _symbol = MarketRepository.watchlist.first;
  bool _isAbove = true;
  bool _saving = false;

  @override
  void dispose() {
    _price.dispose();
    super.dispose();
  }

  String? _checkPrice(String? text) {
    final target = double.tryParse((text ?? '').trim());
    if (target == null || !target.isFinite || target <= 0) {
      return context.tr('Enter a price above zero');
    }
    // A target that is already reached would fire immediately.
    final now = context.read<LivePriceViewModel>().latest(_symbol)?.price;
    if (now == null) return null;
    if (_isAbove && target <= now) {
      return context.tr('Must be higher than the current price');
    }
    if (!_isAbove && target >= now) {
      return context.tr('Must be lower than the current price');
    }
    return null;
  }

  Future<void> _save() async {
    if (_saving || !_formKey.currentState!.validate()) return;
    setState(() => _saving = true);
    final allowed = await context.read<AlertViewModel>().create(
      symbol: _symbol,
      isAbove: _isAbove,
      targetPrice: double.parse(_price.text.trim()),
    );
    if (mounted) Navigator.pop(context, allowed);
  }

  @override
  Widget build(BuildContext context) {
    final now = context.watch<LivePriceViewModel>().latest(_symbol)?.price;
    return Padding(
      // viewInsets is the space the keyboard takes.
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: SingleChildScrollView(
        child: Form(
          key: _formKey,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              InputDecorator(
                decoration: InputDecoration(labelText: context.tr('Coin')),
                child: DropdownButtonHideUnderline(
                  child: DropdownButton<String>(
                    value: _symbol,
                    isExpanded: true,
                    isDense: true,
                    items: [
                      for (final symbol in MarketRepository.watchlist)
                        DropdownMenuItem(
                          value: symbol,
                          child: Text(coinName(symbol)),
                        ),
                    ],
                    onChanged: (symbol) => setState(() => _symbol = symbol!),
                  ),
                ),
              ),
              // A RadioGroup holds the selected value of its Radio buttons.
              RadioGroup<bool>(
                groupValue: _isAbove,
                onChanged: (value) => setState(() => _isAbove = value!),
                child: Column(
                  children: [
                    RadioListTile(
                      value: true,
                      title: Text(context.tr('Goes above')),
                    ),
                    RadioListTile(
                      value: false,
                      title: Text(context.tr('Goes below')),
                    ),
                  ],
                ),
              ),
              TextFormField(
                key: const Key('target'),
                controller: _price,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                decoration: InputDecoration(
                  labelText: context.tr('Target price (USDT)'),
                  helperText: now == null
                      ? null
                      : context.tr('Current price: {0}', [formatPrice(now)]),
                ),
                validator: _checkPrice,
              ),
              const SizedBox(height: 16),
              FilledButton(
                onPressed: _saving ? null : _save,
                child: Text(context.tr('Save alert')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
