import 'package:flutter/material.dart';
import 'package:flutter/services.dart';

import '../../l10n/translations.dart';
import '../../models/user_profile.dart';
import 'auth_form.dart';

/// A dialog with a few validated text boxes. It returns what was typed, or
/// null if the user cancelled.
class FormDialog extends StatefulWidget {
  const FormDialog({
    super.key,
    required this.title,
    required this.fields,
    required this.action,
    this.message,
  });

  final String title;
  final String? message;
  final String action; // the text of the confirm button
  final List<DialogField> fields;

  static Future<List<String>?> show(BuildContext context, FormDialog dialog) =>
      showDialog<List<String>>(context: context, builder: (_) => dialog);

  @override
  State<FormDialog> createState() => _FormDialogState();
}

/// One box of a [FormDialog].
class DialogField {
  const DialogField(
    this.label,
    this.validator, {
    this.initial = '',
    this.hidden = false,
    this.keyboard,
  });

  final String label;
  final String? Function(String value, List<String> all) validator;
  final String initial;
  final bool hidden;
  final TextInputType? keyboard;

  static const _digits = TextInputType.number;

  static List<DialogField> newPin(BuildContext context) => [
    DialogField(
      context.tr('New 4-digit PIN'),
      (v, _) =>
          RegExp(r'^\d{4}$').hasMatch(v) ? null : context.tr('Enter 4 digits'),
      hidden: true,
      keyboard: _digits,
    ),
    DialogField(
      context.tr('Type it again'),
      (v, all) => v == all.first ? null : context.tr('The PINs do not match'),
      hidden: true,
      keyboard: _digits,
    ),
  ];

  static List<DialogField> newPassword(BuildContext context) => [
    DialogField(
      context.tr('Current password'),
      (v, _) => v.isEmpty ? context.tr('Enter your password') : null,
      hidden: true,
    ),
    DialogField(
      context.tr('New password'),
      (v, _) => PasswordField.checkLength(context, v),
      hidden: true,
    ),
    DialogField(
      context.tr('Type it again'),
      (v, all) => v == all[1] ? null : context.tr('Passwords do not match'),
      hidden: true,
    ),
  ];

  static DialogField username(BuildContext context, String current) =>
      DialogField(
        context.tr('Username'),
        (v, _) => UserProfile.usernameFormat.hasMatch(v)
            ? null
            : context.tr('3 to 20 letters, numbers or _'),
        initial: current,
      );
}

class _FormDialogState extends State<FormDialog> {
  final _formKey = GlobalKey<FormState>();
  late final _controllers = [
    for (final f in widget.fields) TextEditingController(text: f.initial),
  ];

  @override
  void dispose() {
    for (final c in _controllers) {
      c.dispose();
    }
    super.dispose();
  }

  List<String> get _values => [for (final c in _controllers) c.text];

  void _submit() {
    if (_formKey.currentState!.validate()) Navigator.pop(context, _values);
  }

  @override
  Widget build(BuildContext context) {
    return AlertDialog(
      title: Text(widget.title),
      scrollable: true,
      content: Form(
        key: _formKey,
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (widget.message != null) Text(widget.message!),
            for (var i = 0; i < widget.fields.length; i++)
              TextFormField(
                key: Key('field$i'),
                controller: _controllers[i],
                obscureText: widget.fields[i].hidden,
                keyboardType: widget.fields[i].keyboard,
                inputFormatters: [
                  if (widget.fields[i].keyboard == TextInputType.number)
                    LengthLimitingTextInputFormatter(4),
                ],
                decoration: InputDecoration(labelText: widget.fields[i].label),
                validator: (v) => widget.fields[i].validator(v ?? '', _values),
              ),
          ],
        ),
      ),
      actions: [
        TextButton(
          onPressed: () => Navigator.pop(context),
          child: Text(context.tr('Cancel')),
        ),
        FilledButton(onPressed: _submit, child: Text(widget.action)),
      ],
    );
  }
}
