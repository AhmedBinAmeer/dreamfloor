import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../viewmodels/lock_view_model.dart';
import 'dream_background.dart';

/// Covers the whole app until the PIN or fingerprint is accepted. It has its
/// own number pad, because it sits above the Navigator (no keyboard needed).
class LockScreen extends StatefulWidget {
  const LockScreen({super.key});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  String _pin = '';

  @override
  void initState() {
    super.initState();
    // Offer the fingerprint as soon as the screen is shown.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) context.read<LockViewModel>().unlockWithBiometrics();
    });
  }

  void _press(String digit) {
    if (_pin.length == 4) return;
    setState(() => _pin += digit);
    if (_pin.length == 4) {
      context.read<LockViewModel>().unlockWithPin(_pin).then((_) {
        if (mounted) setState(() => _pin = '');
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final lock = context.watch<LockViewModel>();
    // Opaque, so nothing behind the lock can be seen.
    return DreamBackground(
      child: Scaffold(
        body: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: Column(
                children: [
                  const Icon(Icons.lock, size: 48),
                  const SizedBox(height: 12),
                  Text(context.tr('Enter your App PIN')),
                  const SizedBox(height: 12),
                  // One dot per digit typed.
                  Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      for (var i = 0; i < 4; i++)
                        Padding(
                          padding: const EdgeInsets.all(6),
                          child: Icon(
                            i < _pin.length
                                ? Icons.circle
                                : Icons.circle_outlined,
                            size: 16,
                          ),
                        ),
                    ],
                  ),
                  Text(
                    lock.error ?? '',
                    style: TextStyle(color: context.colors.error),
                  ),
                  const SizedBox(height: 8),
                  SizedBox(
                    width: 264,
                    child: Wrap(
                      spacing: 12,
                      runSpacing: 12,
                      alignment: WrapAlignment.end,
                      children: [
                        for (final d in '123456789'.split('')) _key(d),
                        _box(
                          lock.usesBiometrics
                              ? IconButton(
                                  icon: Icon(
                                    Icons.fingerprint,
                                    size: 32,
                                    semanticLabel: context.tr(
                                      'Use fingerprint',
                                    ),
                                  ),
                                  onPressed: lock.unlockWithBiometrics,
                                )
                              : null,
                        ),
                        _key('0'),
                        _box(
                          IconButton(
                            icon: Icon(
                              Icons.backspace_outlined,
                              semanticLabel: context.tr('Delete digit'),
                            ),
                            onPressed: () => setState(() {
                              if (_pin.isNotEmpty) {
                                _pin = _pin.substring(0, _pin.length - 1);
                              }
                            }),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 16),
                  TextButton(
                    onPressed: lock.usePasswordInstead,
                    child: Text(context.tr('Use email and password instead')),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }

  Widget _box(Widget? child) => SizedBox(width: 80, height: 64, child: child);

  Widget _key(String digit) => _box(
    OutlinedButton(
      onPressed: () => _press(digit),
      child: Text(digit, style: const TextStyle(fontSize: 22)),
    ),
  );
}
