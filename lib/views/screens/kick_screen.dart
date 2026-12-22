import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../models/alert.dart';
import '../../viewmodels/alert_view_model.dart';
import '../widgets/alert_sheet.dart';
import '../widgets/empty_state.dart';
import '../widgets/formatters.dart';

/// The Kick: price alerts. Opened from the Drawer.
class KickScreen extends StatelessWidget {
  const KickScreen({super.key});

  Future<void> _newAlert(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    // The sheet returns false if notifications are not allowed.
    final allowed = await showModalBottomSheet<bool>(
      context: context,
      isScrollControlled: true, // lets the sheet move above the keyboard
      builder: (context) => const AlertSheet(),
    );
    if (allowed == null) return; // closed without saving
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          allowed
              ? 'Alert saved'
              : 'Alert saved, but notifications are off. '
                    'Allow them in the phone settings.',
        ),
      ),
    );
  }

  void _delete(BuildContext context, Alert alert) {
    final viewModel = context.read<AlertViewModel>();
    viewModel.delete(alert);
    ScaffoldMessenger.of(context)
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(
          content: Text('${coinName(alert.symbol)} alert deleted'),
          persist: false, // go away by itself, even with a button
          action: SnackBarAction(
            label: 'Undo',
            onPressed: () => viewModel.restore(alert),
          ),
        ),
      );
  }

  @override
  Widget build(BuildContext context) {
    final alerts = context.watch<AlertViewModel>().alerts;
    return Scaffold(
      // AppBar adds a back button automatically for a pushed route.
      appBar: AppBar(title: const Text('The Kick')),
      body: SafeArea(
        child: Column(
          children: [
            Padding(
              padding: EdgeInsets.all(12),
              child: Text(
                'Alerts are checked while Dreamfloor is open.',
                style: TextStyle(color: context.colors.onSurfaceVariant),
              ),
            ),
            Expanded(
              child: alerts.isEmpty
                  ? const Center(
                      child: SingleChildScrollView(
                        child: EmptyState(
                          icon: Icons.notifications_none,
                          message: 'No alerts yet.',
                        ),
                      ),
                    )
                  : ListView.builder(
                      padding: const EdgeInsets.symmetric(horizontal: 8),
                      itemCount: alerts.length,
                      itemBuilder: (context, index) =>
                          _row(context, alerts[index]),
                    ),
            ),
            Padding(
              padding: const EdgeInsets.all(12),
              child: SizedBox(
                width: double.infinity,
                child: FilledButton.icon(
                  onPressed: () => _newAlert(context),
                  icon: const Icon(Icons.add_alert),
                  label: const Text('New alert'),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _row(BuildContext context, Alert alert) {
    final colour = alert.isAbove
        ? context.colors.primary
        : context.colors.error;
    // Dismissible: swipe the row sideways to delete it.
    return Dismissible(
      key: ValueKey(alert.id), // tells Flutter which row was swiped
      onDismissed: (_) => _delete(context, alert),
      background: const _DeleteBackground(Alignment.centerLeft),
      secondaryBackground: const _DeleteBackground(Alignment.centerRight),
      child: Card(
        color: context.colors.surfaceContainer,
        child: ListTile(
          leading: Icon(
            alert.isAbove ? Icons.trending_up : Icons.trending_down,
            color: colour,
          ),
          title: Text(
            '${coinName(alert.symbol)} goes '
            '${alert.isAbove ? 'above' : 'below'} '
            '${formatPrice(alert.targetPrice)}',
          ),
          subtitle: Text(
            alert.isActive ? 'Waiting' : 'Triggered',
            style: TextStyle(
              color: alert.isActive
                  ? context.colors.onSurfaceVariant
                  : context.colors.secondary,
            ),
          ),
        ),
      ),
    );
  }
}

/// The red strip with a bin, seen while swiping.
class _DeleteBackground extends StatelessWidget {
  const _DeleteBackground(this.alignment);

  final Alignment alignment;

  @override
  Widget build(BuildContext context) {
    return Container(
      color: context.colors.error,
      alignment: alignment,
      padding: const EdgeInsets.symmetric(horizontal: 24),
      child: Icon(Icons.delete, color: context.colors.onError),
    );
  }
}
