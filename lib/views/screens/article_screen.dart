import 'package:flutter/material.dart';
import 'package:webview_flutter/webview_flutter.dart';

import '../widgets/candle_loader.dart';
import '../../l10n/translations.dart';
import '../../models/lesson.dart';
import '../widgets/error_message.dart';

/// Shows a lesson's article inside the app with a WebView.
class ArticleScreen extends StatefulWidget {
  const ArticleScreen({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<ArticleScreen> createState() => _ArticleScreenState();
}

class _ArticleScreenState extends State<ArticleScreen> {
  late final WebViewController _controller;
  bool _isLoading = true;
  bool _failed = false;

  @override
  void initState() {
    super.initState();
    // The article reads fine without JavaScript, so it stays switched off.
    _controller = WebViewController()
      ..setNavigationDelegate(
        NavigationDelegate(
          // Links may only lead to other Wikipedia pages.
          onNavigationRequest: (request) =>
              Uri.parse(request.url).host.endsWith('wikipedia.org')
              ? NavigationDecision.navigate
              : NavigationDecision.prevent,
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            // A missing picture is not a failed page.
            if (mounted && (error.isForMainFrame ?? false)) {
              setState(() => _failed = true);
            }
          },
        ),
      )
      ..loadRequest(Uri.parse(widget.lesson.article));
  }

  void _retry() {
    setState(() {
      _failed = false;
      _isLoading = true;
    });
    _controller.loadRequest(Uri.parse(widget.lesson.article));
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(widget.lesson.title)),
      body: _failed
          ? Center(
              child: ErrorMessage(
                message: context.tr(
                  'The article needs an internet connection.',
                ),
                onRetry: _retry,
              ),
            )
          : Stack(
              children: [
                WebViewWidget(controller: _controller),
                if (_isLoading) const Center(child: CandleLoader.large()),
              ],
            ),
    );
  }
}
