import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/strategy_config.dart';
import '../../strategies/strategy_factory.dart';
import '../../viewmodels/architect_view_model.dart';

/// Creates a strategy, or edits [existing].
class StrategyFormScreen extends StatefulWidget {
  const StrategyFormScreen({super.key, this.existing});

  final StrategyConfig? existing;

  @override
  State<StrategyFormScreen> createState() => _StrategyFormScreenState();
}

class _StrategyFormScreenState extends State<StrategyFormScreen> {
  final _formKey = GlobalKey<FormState>();
  late final _nameController = TextEditingController(
    text: widget.existing?.name,
  );
  late String _type = widget.existing?.type ?? 'smaCrossover';
  late Map<String, num> _params = {
    ...StrategyFactory.defaultsOf(_type),
    ...?widget.existing?.params,
  };
  String? _problem; // settings that contradict each other

  @override
  void dispose() {
    _nameController.dispose();
    super.dispose();
  }

  Future<void> _save() async {
    final problem = StrategyFactory.validate(_type, _params);
    setState(() => _problem = problem);
    // validate() runs every validator in the Form and shows the messages.
    if (!_formKey.currentState!.validate() || problem != null) return;

    final messenger = ScaffoldMessenger.of(context);
    final navigator = Navigator.of(context);
    await context.read<ArchitectViewModel>().save(
      StrategyConfig(
        id: widget.existing?.id, // null means "insert a new one"
        name: _nameController.text.trim(),
        type: _type,
        params: _params,
        createdAt: widget.existing?.createdAt ?? DateTime.now(),
      ),
    );
    if (!mounted) return;
    navigator.pop();
    messenger.showSnackBar(
      SnackBar(content: Text(context.tr('Strategy saved'))),
    );
  }

  @override
  Widget build(BuildContext context) {
    final isNew = widget.existing == null;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          isNew ? context.tr('New strategy') : context.tr('Edit strategy'),
        ),
      ),
      body: Form(
        key: _formKey,
        child: ListView(
          padding: const EdgeInsets.all(16),
          children: [
            TextFormField(
              controller: _nameController,
              maxLength: 30,
              decoration: InputDecoration(labelText: context.tr('Name')),
              validator: (text) => (text ?? '').trim().isEmpty
                  ? context.tr('Give your strategy a name')
                  : null,
            ),
            DropdownButtonFormField<String>(
              initialValue: _type,
              decoration: InputDecoration(
                labelText: context.tr('Strategy type'),
              ),
              items: [
                for (final entry in StrategyFactory.types.entries)
                  DropdownMenuItem(value: entry.key, child: Text(entry.value)),
              ],
              onChanged: (type) => setState(() {
                _type = type!;
                _params = StrategyFactory.defaultsOf(_type);
                _problem = null;
              }),
            ),
            const SizedBox(height: 16),
            if (_type == 'buyAndHold')
              Text(context.tr('Buys on the first day and holds. No settings.')),
            for (final spec in StrategyFactory.parametersOf(_type)) ...[
              Text('${spec.label}: ${_params[spec.key]}'),
              Slider(
                key: Key(spec.key),
                value: _params[spec.key]!.toDouble(),
                min: spec.min.toDouble(),
                max: spec.max.toDouble(),
                divisions: spec.max - spec.min, // whole numbers only
                // The theme's empty track is hard to see on the dark background.
                inactiveColor: context.colors.onSurfaceVariant.withValues(
                  alpha: 0.3,
                ),
                label: '${_params[spec.key]}',
                onChanged: (value) => setState(() {
                  _params = {..._params, spec.key: value.round()};
                  _problem = null;
                }),
              ),
            ],
            if (_problem != null)
              Text(_problem!, style: TextStyle(color: context.colors.error)),
            const SizedBox(height: 16),
            FilledButton(onPressed: _save, child: Text(context.tr('Save'))),
          ],
        ),
      ),
    );
  }
}
