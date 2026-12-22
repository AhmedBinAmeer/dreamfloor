import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../viewmodels/auth_view_model.dart';
import '../widgets/auth_form.dart';

/// Creates a new account.
class RegisterScreen extends StatefulWidget {
  const RegisterScreen({super.key});

  @override
  State<RegisterScreen> createState() => _RegisterScreenState();
}

class _RegisterScreenState extends State<RegisterScreen> {
  final _formKey = GlobalKey<FormState>();
  final _name = TextEditingController();
  final _email = TextEditingController();
  final _password = TextEditingController();
  final _confirm = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _email.dispose();
    _password.dispose();
    _confirm.dispose();
    super.dispose();
  }

  void _submit() {
    final auth = context.read<AuthViewModel>();
    if (auth.isBusy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus();
    auth.register(_name.text.trim(), _email.text.trim(), _password.text);
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return AuthForm(
      formKey: _formKey,
      title: 'Create your account',
      fields: [
        TextFormField(
          key: const Key('name'),
          controller: _name,
          textInputAction: TextInputAction.next,
          textCapitalization: TextCapitalization.words,
          decoration: const InputDecoration(labelText: 'Name'),
          validator: (value) =>
              (value ?? '').trim().isEmpty ? 'Enter your name' : null,
        ),
        EmailField(key: const Key('email'), controller: _email),
        PasswordField(
          key: const Key('password'),
          controller: _password,
          validator: PasswordField.checkLength,
        ),
        PasswordField(
          key: const Key('confirm'),
          label: 'Confirm password',
          controller: _confirm,
          // Compared with the first box, so a typing mistake is caught.
          validator: (value) =>
              value == _password.text ? null : 'Passwords do not match',
          onSubmitted: _submit,
        ),
      ],
      submitLabel: 'Create account',
      onSubmit: _submit,
      switchLabel: 'I already have an account',
      onSwitch: () => Navigator.pop(context),
      isBusy: auth.isBusy,
      error: auth.error,
      extras: [
        GoogleButton(onPressed: auth.isBusy ? null : auth.signInWithGoogle),
      ],
    );
  }
}
