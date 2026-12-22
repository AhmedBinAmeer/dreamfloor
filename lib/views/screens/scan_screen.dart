import 'package:flutter/material.dart';
import 'package:mobile_scanner/mobile_scanner.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';

/// Builds the camera view; [onCode] is called with the text of a scanned code.
/// Tests give a fake one, because there is no camera there.
typedef ScannerBuilder = Widget Function(void Function(String code) onCode);

Widget cameraScanner(void Function(String code) onCode) => MobileScanner(
  onDetect: (capture) {
    final code = capture.barcodes.firstOrNull?.rawValue;
    if (code != null) onCode(code);
  },
  errorBuilder: (context, error) => Center(
    child: Padding(
      padding: EdgeInsets.all(24),
      child: Text(
        context.tr(
          'The camera is not available. Allow it in the phone settings.',
        ),
        textAlign: TextAlign.center,
      ),
    ),
  ),
);

/// Scans one QR code and returns its text to the screen that opened it.
class ScanScreen extends StatefulWidget {
  const ScanScreen({super.key});

  @override
  State<ScanScreen> createState() => _ScanScreenState();
}

class _ScanScreenState extends State<ScanScreen> {
  bool _done = false; // the camera reports the same code many times

  void _onCode(String code) {
    if (_done || !mounted) return;
    _done = true;
    Navigator.pop(context, code);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Scan a strategy'))),
      body: context.read<ScannerBuilder>()(_onCode),
    );
  }
}
