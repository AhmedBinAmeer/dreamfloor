import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../app/theme.dart';
import '../../viewmodels/auth_view_model.dart';

/// Shown until the link in the verification email has been clicked.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  Future<void> _resend(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final problem = await context.read<AuthViewModel>().resendVerification();
    messenger.showSnackBar(
      SnackBar(content: Text(problem ?? 'Verification email sent')),
    );
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      appBar: AppBar(title: const Text('Verify your email')),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.mark_email_unread, size: 72),
              const SizedBox(height: 16),
              Text(
                'We sent a link to ${auth.user?.email}. Open it, then come '
                'back and tap the button. Look in the spam folder too.',
                textAlign: TextAlign.center,
              ),
              const SizedBox(height: 16),
              if (auth.error != null)
                Text(
                  auth.error!,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: context.colors.error),
                ),
              const SizedBox(height: 12),
              FilledButton(
                onPressed: auth.isBusy ? null : auth.checkVerification,
                child: const Text("I've verified"),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : () => _resend(context),
                child: const Text('Resend the email'),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : auth.signOut,
                child: const Text('Log out'),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
