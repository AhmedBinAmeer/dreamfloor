import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../viewmodels/auth_view_model.dart';

/// Shown until the link in the verification email has been clicked.
class VerifyEmailScreen extends StatelessWidget {
  const VerifyEmailScreen({super.key});

  Future<void> _resend(BuildContext context) async {
    final messenger = ScaffoldMessenger.of(context);
    final sent = context.tr('Verification email sent');
    final problem = await context.read<AuthViewModel>().resendVerification();
    messenger.showSnackBar(SnackBar(content: Text(problem ?? sent)));
  }

  @override
  Widget build(BuildContext context) {
    final auth = context.watch<AuthViewModel>();
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Verify your email'))),
      body: Center(
        child: SingleChildScrollView(
          padding: const EdgeInsets.all(24),
          child: Column(
            children: [
              const Icon(Icons.mark_email_unread, size: 72),
              const SizedBox(height: 16),
              Text(
                context.tr(
                  'We sent a link to {0}. Open it, then come back and tap the button. Look in the spam folder too.',
                  [auth.user?.email],
                ),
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
                child: Text(context.tr("I've verified")),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : () => _resend(context),
                child: Text(context.tr('Resend the email')),
              ),
              TextButton(
                onPressed: auth.isBusy ? null : auth.signOut,
                child: Text(context.tr('Log out')),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
