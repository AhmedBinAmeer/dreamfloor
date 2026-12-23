import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import 'candle_loader.dart';
import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../engine/trading_engine.dart';
import '../../engine/voice_parser.dart';
import '../../models/order.dart';
import '../../services/speech_service.dart';
import '../../viewmodels/live_price_view_model.dart';
import 'formatters.dart';
import 'order_sheet.dart';

/// Say or type an order. It opens the normal order form, already filled in,
/// where the user still has to review and confirm it.
class VoiceOrderSheet extends StatefulWidget {
  const VoiceOrderSheet({super.key});

  @override
  State<VoiceOrderSheet> createState() => _VoiceOrderSheetState();
}

class _VoiceOrderSheetState extends State<VoiceOrderSheet> {
  final _controller = TextEditingController();
  SpeechService? _speech;
  bool _isListening = false;
  String? _error;

  @override
  void initState() {
    super.initState();
    _speech = context.read<SpeechService?>();
  }

  @override
  void dispose() {
    _speech?.stop(); // switch the microphone off
    _controller.dispose();
    super.dispose();
  }

  Future<void> _listen() async {
    setState(() {
      _isListening = true;
      _error = null;
    });
    final started = await _speech?.listen(
      onWords: (words) {
        if (mounted) setState(() => _controller.text = words);
      },
      onDone: () {
        if (mounted) setState(() => _isListening = false);
      },
    );
    if (!mounted || started == true) return;
    setState(() {
      _isListening = false;
      _error = context.tr('Speech is not available. Type your order instead.');
    });
  }

  void _open() {
    final order = parseVoiceOrder(_controller.text);
    if (order == null) {
      setState(
        () => _error = context.tr(
          'Not understood. Try "buy 500 USDT of bitcoin".',
        ),
      );
      return;
    }
    final live = context.read<LivePriceViewModel>();
    final price = live.latest(order.symbol)?.price;
    if (price == null || !live.isRecent(order.symbol)) {
      setState(() => _error = context.tr('No recent price for that coin yet.'));
      return;
    }

    // The form wants USDT for a buy and coins for a sell.
    var amount = order.amount;
    if (order.side == OrderSide.buy && !order.inUsdt) {
      amount = TradingEngine().buyCost(order.amount, price);
    } else if (order.side == OrderSide.sell && order.inUsdt) {
      amount = order.amount / price;
    }

    final navigator = Navigator.of(context);
    navigator.pop(); // close this sheet first
    showModalBottomSheet<void>(
      context: navigator.context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) => OrderSheet(
        symbol: order.symbol,
        price: price,
        side: order.side,
        amount: amount,
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    final heard = parseVoiceOrder(_controller.text);
    return SingleChildScrollView(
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
            context.tr('Voice order'),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 4),
          Text(
            context.tr(
              'Say "buy 500 USDT of bitcoin" or "sell 2 ethereum". Nothing is traded until you confirm it.',
            ),
          ),
          TextField(
            key: const Key('command'),
            controller: _controller,
            decoration: InputDecoration(
              labelText: context.tr('Your order'),
              suffixIcon: IconButton(
                tooltip: context.tr('Speak'),
                icon: Icon(_isListening ? Icons.hearing : Icons.mic),
                onPressed: _isListening ? null : _listen,
              ),
            ),
            onChanged: (_) => setState(() => _error = null),
          ),
          const SizedBox(height: 8),
          if (_isListening) const Center(child: CandleLoader.medium()),
          if (heard != null)
            Text(
              context.tr(
                heard.inUsdt
                    ? (heard.side == OrderSide.buy
                          ? 'Buy {0} USDT of {1}'
                          : 'Sell {0} USDT of {1}')
                    : (heard.side == OrderSide.buy
                          ? 'Buy {0} {1}'
                          : 'Sell {0} {1}'),
                [formatQuantity(heard.amount), coinName(heard.symbol)],
              ),
            ),
          if (_error != null)
            Text(_error!, style: TextStyle(color: context.colors.error)),
          const SizedBox(height: 8),
          FilledButton(
            onPressed: _open,
            child: Text(context.tr('Fill in the order')),
          ),
        ],
      ),
    );
  }
}
