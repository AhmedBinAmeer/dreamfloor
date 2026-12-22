import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/settings_view_model.dart';

/// The rupee rate in Settings: download it, or type your own.
class PkrRateTile extends StatelessWidget {
  const PkrRateTile({super.key});

  Future<void> _refresh(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final ok = await context.read<SettingsViewModel>().refreshPkrRate();
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          ok ? 'Rate updated' : 'Could not get the rate. Type it instead.',
        ),
      ),
    );
  }

  Future<void> _edit(BuildContext context) async {
    final settings = context.read<SettingsViewModel>();
    final rate = await showDialog<double>(
      context: context,
      builder: (context) => _RateDialog(current: settings.pkrRate),
    );
    if (rate != null) await settings.setPkrRate(rate);
  }

  @override
  Widget build(BuildContext context) {
    final rate = context.watch<SettingsViewModel>().pkrRate;
    return ListTile(
      title: Text(
        rate > 0 ? '1 USDT = ${rate.toStringAsFixed(2)} PKR' : 'No rate yet',
      ),
      subtitle: const Text('Downloaded rates: Exchange Rate API'),
      trailing: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          IconButton(
            tooltip: 'Download the latest rate',
            icon: const Icon(Icons.refresh),
            onPressed: () => _refresh(context),
          ),
          IconButton(
            tooltip: 'Type a rate',
            icon: const Icon(Icons.edit),
            onPressed: () => _edit(context),
          ),
        ],
      ),
    );
  }
}

class _RateDialog extends StatefulWidget {
  const _RateDialog({required this.current});

  final double current;

  @override
  State<_RateDialog> createState() => _RateDialogState();
}

class _RateDialogState extends State<_RateDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _rate = TextEditingController(
    text: widget.current > 0 ? widget.current.toStringAsFixed(2) : '',
  );

  @override
  void dispose() {
    _rate.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: const Text('Rupees per USDT'),
      content: Form(
        key: _formKey,
        child: TextFormField(
          key: const Key('rate'),
          controller: _rate,
          autofocus: true,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          validator: (text) {
            final rate = double.tryParse((text ?? '').trim());
            return rate == null || !rate.isFinite || rate <= 0
                ? 'Enter a number above zero'
                : null;
          },
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: const Text('Cancel'),
        ),
        FilledButton(
          onPressed: () {
            if (!_formKey.currentState!.validate()) return;
            Navigator.pop(context, double.parse(_rate.text.trim()));
          },
          child: const Text('Save'),
        ),
      ],
    );
  }
}
