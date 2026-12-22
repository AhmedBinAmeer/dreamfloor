import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/routes.dart';
import '../../viewmodels/auth_view_model.dart';
import '../widgets/account_dialogs.dart';
import '../widgets/auth_form.dart';

/// Email and password login.
class LoginScreen extends StatefulWidget {
  const LoginScreen({super.key});

  @override
  State<LoginScreen> createState() => _LoginScreenState();
}

class _LoginScreenState extends State<LoginScreen> {
  final _formKey = GlobalKey<FormState>();
  final _email = TextEditingController();
  final _password = TextEditingController();

  @override
  void dispose() {
    // Controllers hold resources, so free them with the screen.
    _email.dispose();
    _password.dispose();
    super.dispose();
  }

  void _submit() {
    final auth = context.read<AuthViewModel>();
    if (auth.isBusy || !_formKey.currentState!.validate()) return;
    FocusScope.of(context).unfocus(); // hide the keyboard
    auth.signIn(_email.text.trim(), _password.text);
  }

  Future<void> _forgotPassword() async {
    final auth = context.read<AuthViewModel>();
    final messenger = ScaffoldMessenger.of(context);
    final values = await FormDialog.show(
      context,
      FormDialog(
        title: 'Reset password',
        message: 'We will email you a link to choose a new password.',
        action: 'Send link',
        fields: [
          DialogField(
            'Email',
            (v, _) => v.contains('@') ? null : 'Enter a valid email',
            initial: _email.text.trim(),
            keyboard: TextInputType.emailAddress,
          ),
        ],
      ),
    );
    if (values == null) return;
    final problem = await auth.sendPasswordReset(values.first.trim());
    // Worded so that it does not reveal which emails have accounts.
    messenger.showSnackBar(
      SnackBar(
        content: Text(
          problem ?? 'If that email has an account, a reset link is on its way',
        ),
      ),
    );
  }

  Future<void> _openRegister() async {
    final auth = context.read<AuthViewModel>();
    auth.clearError();
    await Navigator.pushNamed(context, AppRoutes.register);
    auth.clearError(); // an error from Register does not belong here
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return AuthForm(
      formKey: _formKey,
      title: 'Welcome back',
      fields: [
        EmailField(key: const Key('email'), controller: _email),
        PasswordField(
          key: const Key('password'),
          controller: _password,
          validator: PasswordField.checkLength,
          onSubmitted: _submit,
        ),
      ],
      submitLabel: 'Log in',
      onSubmit: _submit,
      switchLabel: 'New here? Create an account',
      onSwitch: _openRegister,
      isBusy: auth.isBusy,
      error: auth.error,
      extras: [
        TextButton(
          onPressed: auth.isBusy ? null : _forgotPassword,
          child: const Text('Forgot password?'),
        ),
        GoogleButton(onPressed: auth.isBusy ? null : auth.signInWithGoogle),
      ],
    );
  }
}
