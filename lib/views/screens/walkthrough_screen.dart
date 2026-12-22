import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../viewmodels/trading_view_model.dart';

/// Totem: a step-by-step guide to a first paper trade.
class WalkthroughScreen extends StatefulWidget {
  const WalkthroughScreen({super.key});

  @override
  State<WalkthroughScreen> createState() => _WalkthroughScreenState();
}

class _WalkthroughScreenState extends State<WalkthroughScreen> {
  int _step = 0; // the step that is open

  static const _steps = [
    (
      'Pick a coin',
      'Open The Dream, the first tab. Every coin shows its live price. '
          'Tap one, for example BTC, to see its chart.',
    ),
    (
      'Press Buy',
      'On the coin screen press Buy. Leave Market selected: a market order '
          'trades at once at the current price.',
    ),
    (
      'Choose an amount',
      'Type an amount in USDT, or drag the slider to use part of your '
          'balance. The sheet shows the quantity, the 0.1% fee and the total.',
    ),
    (
      'Review and confirm',
      'Press Review order, read the summary, then press Confirm. '
          'You now own the coin. It is virtual money, so nothing is at risk.',
    ),
    (
      'Check your result',
      'Open Reality Check, the last tab, to see your portfolio value, your '
          'profit or loss and the trade in your history.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    // The last step can tell whether the user really made a trade.
    final traded = context.watch<TradingViewModel>().history.isNotEmpty;
    final last = _steps.length - 1;

    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Your first trade'))),
      body: Stepper(
        currentStep: _step,
        onStepTapped: (index) => setState(() => _step = index),
        onStepCancel: _step == 0 ? null : () => setState(() => _step--),
        onStepContinue: () {
          if (_step < last) {
            setState(() => _step++);
          } else {
            Navigator.pop(context);
          }
        },
        controlsBuilder: (context, details) => Padding(
          padding: const EdgeInsets.only(top: 12),
          // Wrap puts a button on the next line when the row is too narrow.
          child: Wrap(
            spacing: 8,
            children: [
              FilledButton(
                onPressed: details.onStepContinue,
                child: Text(
                  _step == last ? context.tr('Finish') : context.tr('Next'),
                ),
              ),
              if (_step > 0)
                TextButton(
                  onPressed: details.onStepCancel,
                  child: Text(context.tr('Back')),
                ),
              if (_step < last)
                // The home screen is the first route, so this goes back to it.
                TextButton(
                  onPressed: () =>
                      Navigator.popUntil(context, (route) => route.isFirst),
                  child: Text(context.tr('Open The Dream')),
                ),
            ],
          ),
        ),
        steps: [
          for (var i = 0; i < _steps.length; i++)
            Step(
              title: Text(context.tr(_steps[i].$1)),
              isActive: i == _step,
              state: i < _step ? StepState.complete : StepState.indexed,
              content: Align(
                alignment: AlignmentDirectional.centerStart,
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(context.tr(_steps[i].$2)),
                    if (i == last) ...[
                      const SizedBox(height: 8),
                      Text(
                        traded
                            ? context.tr('You have made a trade. Well done!')
                            : context.tr('You have not made a trade yet.'),
                        style: TextStyle(
                          fontWeight: FontWeight.w600,
                          color: traded
                              ? Theme.of(context).colorScheme.primary
                              : Theme.of(context).colorScheme.onSurfaceVariant,
                        ),
                      ),
                    ],
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
