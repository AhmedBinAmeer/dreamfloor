import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/routes.dart';
import '../../models/lesson.dart';
import '../../viewmodels/progress_view_model.dart';

/// Totem: learning mode. Opened from the Drawer.
class TotemScreen extends StatefulWidget {
  const TotemScreen({super.key});

  @override
  State<TotemScreen> createState() => _TotemScreenState();
}

class _TotemScreenState extends State<TotemScreen> {
  final Set<int> _open = {}; // which lessons are expanded

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Totem'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          ExpansionPanelList(
            expansionCallback: (index, isExpanded) => setState(() {
              isExpanded ? _open.add(index) : _open.remove(index);
            }),
            children: [
              for (var i = 0; i < Lesson.all.length; i++)
                _panel(context, i, Lesson.all[i]),
            ],
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: () =>
                Navigator.pushNamed(context, AppRoutes.walkthrough),
            icon: const Icon(Icons.flag),
            label: Text(context.tr('Guide me through my first trade')),
          ),
          const SizedBox(height: 8),
          OutlinedButton(
            onPressed: () => Navigator.pushNamed(context, AppRoutes.onboarding),
            child: Text(context.tr('Show the introduction again')),
          ),
        ],
      ),
    );
  }

  ExpansionPanel _panel(BuildContext context, int index, Lesson lesson) {
    final best = context
        .watch<ProgressViewModel>()
        .progress
        .quizScores[lesson.title];
    return ExpansionPanel(
      isExpanded: _open.contains(index),
      canTapOnHeader: true,
      headerBuilder: (context, isExpanded) => ListTile(
        title: Text(lesson.title),
        subtitle: best == null
            ? null
            : Text(
                context.tr('Quiz best: {0} of {1}', [
                  best,
                  lesson.questions.length,
                ]),
              ),
      ),
      body: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(lesson.summary),
            Wrap(
              spacing: 8,
              children: [
                TextButton(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.article,
                    arguments: lesson,
                  ),
                  child: Text(context.tr('Read more')),
                ),
                FilledButton.tonal(
                  onPressed: () => Navigator.pushNamed(
                    context,
                    AppRoutes.quiz,
                    arguments: lesson,
                  ),
                  child: Text(context.tr('Take the quiz')),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
