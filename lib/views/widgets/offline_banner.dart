import 'package:flutter/material.dart';

import '../../app/theme.dart';

/// The strip shown at the top of a screen when there is no network.
class OfflineBanner extends StatelessWidget {
  const OfflineBanner({super.key});

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      color: AppColors.profitGold,
      padding: const EdgeInsets.all(8),
      child: const Text(
        'Offline - showing cached data',
        textAlign: TextAlign.center,
        style: TextStyle(color: AppColors.midnight),
      ),
    );
  }
}
