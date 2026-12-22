import 'package:flutter/material.dart';
import 'package:qr_flutter/qr_flutter.dart';

import '../../l10n/translations.dart';
import '../../engine/strategy_code.dart';
import '../../models/strategy_config.dart';

/// Shows a strategy as a QR code for another phone to scan.
Future<void> showStrategyQr(BuildContext context, StrategyConfig strategy) {
  return showDialog<void>(
    context: context,
    builder: (context) => AlertDialog(
      title: Text(strategy.name),
      // A dialog cannot measure the QR code, so it is given a size.
      content: SizedBox(
        width: 240,
        height: 240,
        child: QrImageView(
          data: encodeStrategy(strategy),
          backgroundColor: Colors.white, // scanners need the contrast
          semanticsLabel: context.tr('QR code of {0}', [strategy.name]),
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Close')),
        ),
      ],
    ),
  );
}
