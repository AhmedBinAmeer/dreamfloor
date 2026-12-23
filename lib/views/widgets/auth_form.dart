import 'package:flutter/material.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../app/design_tokens.dart';
import 'candle_loader.dart';
import 'glass.dart';
import 'motion.dart';

/// The layout and fields shared by the Login and Register screens.
class AuthForm extends StatelessWidget {
  const AuthForm({
    super.key,
    required this.formKey,
    required this.title,
    required this.fields,
    required this.submitLabel,
    required this.onSubmit,
    required this.switchLabel,
    required this.onSwitch,
    required this.isBusy,
    this.error,
    this.extras = const [],
  });

  final GlobalKey<FormState> formKey; // used to run all the validators
  final String title;
  final List<Widget> fields;
  final String submitLabel;
  final VoidCallback onSubmit;
  final String switchLabel; // the link to the other screen
  final VoidCallback onSwitch;
  final bool isBusy; // shows a spinner and disables the buttons
  final String? error;
  final List<Widget> extras; // e.g. the Google button, under the main one

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: SafeArea(
        child: Center(
          // Scrolls when the keyboard covers part of the screen.
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(24),
            child: ConstrainedBox(
              constraints: const BoxConstraints(maxWidth: 420),
              // Shakes when a log in or sign up comes back with an error.
              child: _ShakeOnFailure(
                isBusy: isBusy,
                error: error,
                child: GlassCard(
                  padding: const EdgeInsets.all(Space.xl),
                  child: Form(
                    key: formKey,
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        Image.asset('assets/images/logo_icon.png', height: 88),
                        const SizedBox(height: 16),
                        Text(
                          title,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall,
                        ),
                        const SizedBox(height: 24),
                        for (final field in fields) ...[
                          field,
                          const SizedBox(height: 12),
                        ],
                        if (error != null)
                          Text(
                            error!,
                            style: TextStyle(color: context.colors.error),
                          ),
                        const SizedBox(height: 12),
                        FilledButton(
                          onPressed: isBusy ? null : onSubmit,
                          child: isBusy
                              ? CandleLoader.badge(
                                  color: context.colors.onSurfaceVariant,
                                )
                              : Text(submitLabel),
                        ),
                        ...extras,
                        TextButton(
                          onPressed: isBusy ? null : onSwitch,
                          child: Text(switchLabel),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}

/// Counts the attempts that ended with an error, and shakes for each.
class _ShakeOnFailure extends StatefulWidget {
  const _ShakeOnFailure({
    required this.isBusy,
    required this.error,
    required this.child,
  });

  final bool isBusy;
  final String? error;
  final Widget child;

  @override
  State<_ShakeOnFailure> createState() => _ShakeOnFailureState();
}

class _ShakeOnFailureState extends State<_ShakeOnFailure> {
  int _failures = 0;

  @override
  void didUpdateWidget(_ShakeOnFailure old) {
    super.didUpdateWidget(old);
    // The request has just finished, and it failed.
    if (old.isBusy && !widget.isBusy && widget.error != null) _failures++;
  }

  @override
  Widget build(BuildContext context) =>
      Shake(count: _failures, child: widget.child);
}

/// An email box that checks the format.
class EmailField extends StatelessWidget {
  const EmailField({super.key, required this.controller});

  final TextEditingController controller;

  static final _format = RegExp(r'^[^@\s]+@[^@\s]+\.[^@\s]+$');

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: controller,
      keyboardType: TextInputType.emailAddress,
      textInputAction: TextInputAction.next,
      autocorrect: false,
      decoration: InputDecoration(labelText: context.tr('Email')),
      validator: (value) => _format.hasMatch((value ?? '').trim())
          ? null
          : context.tr('Enter a valid email'),
    );
  }
}

/// A hidden password box with a button to show what was typed.
class PasswordField extends StatefulWidget {
  const PasswordField({
    super.key,
    required this.controller,
    required this.validator,
    this.label = 'Password', // English, translated when shown
    this.onSubmitted, // null means "move to the next box"
  });

  final TextEditingController controller;
  final FormFieldValidator<String> validator;
  final String label;
  final VoidCallback? onSubmitted;

  /// Firebase needs at least six characters.
  static String? checkLength(BuildContext context, String? value) =>
      (value ?? '').length < 6 ? context.tr('At least 6 characters') : null;

  @override
  State<PasswordField> createState() => _PasswordFieldState();
}

class _PasswordFieldState extends State<PasswordField> {
  bool _hidden = true;

  @override
  Widget build(BuildContext context) {
    return TextFormField(
      controller: widget.controller,
      obscureText: _hidden,
      textInputAction: widget.onSubmitted == null
          ? TextInputAction.next
          : TextInputAction.done,
      onFieldSubmitted: (_) => widget.onSubmitted?.call(),
      decoration: InputDecoration(
        labelText: context.tr(widget.label),
        suffixIcon: IconButton(
          tooltip: _hidden
              ? context.tr('Show password')
              : context.tr('Hide password'),
          icon: Icon(_hidden ? Icons.visibility : Icons.visibility_off),
          onPressed: () => setState(() => _hidden = !_hidden),
        ),
      ),
      validator: widget.validator,
    );
  }
}

/// "Continue with Google", used on both Login and Register.
class GoogleButton extends StatelessWidget {
  const GoogleButton({super.key, required this.onPressed});

  final VoidCallback? onPressed;

  @override
  Widget build(BuildContext context) {
    return OutlinedButton.icon(
      onPressed: onPressed,
      icon: const Icon(Icons.account_circle),
      label: Text(context.tr('Continue with Google')),
    );
  }
}
