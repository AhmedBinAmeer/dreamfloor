import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../viewmodels/settings_view_model.dart';
import 'formatters.dart';
import '../../l10n/translations.dart';

/// "About PKR ..." under a USDT amount, when rupees are switched on.
class RupeeText extends StatelessWidget {
  const RupeeText({super.key, required this.usdt});

  final double usdt;

  @override
  Widget build(BuildContext context) {
    final rate = context.watch<SettingsViewModel>().activePkrRate;
    if (rate == null) return const SizedBox.shrink();
    return Text(
      context.ltr('≈ PKR ${formatMoney(usdt * rate)}'),
      style: TextStyle(color: context.colors.onSurfaceVariant),
    );
  }
}
