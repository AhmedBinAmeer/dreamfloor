import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/lesson.dart';
import '../../viewmodels/progress_view_model.dart';
import '../widgets/progress_messages.dart';

/// The multiple-choice quiz of one Totem lesson.
class QuizScreen extends StatefulWidget {
  const QuizScreen({super.key, required this.lesson});

  final Lesson lesson;

  @override
  State<QuizScreen> createState() => _QuizScreenState();
}

class _QuizScreenState extends State<QuizScreen> {
  final Map<int, int> _answers = {}; // question number -> chosen option
  bool _submitted = false;

  List<QuizQuestion> get _questions => widget.lesson.questions;

  int get _score => [
    for (var i = 0; i < _questions.length; i++)
      if (_answers[i] == _questions[i].answer) i,
  ].length;

  Future<void> _submit() async {
    setState(() => _submitted = true);
    final messenger = ScaffoldMessenger.of(context);
    final messages = await context.read<ProgressViewModel>().recordQuiz(
      widget.lesson.title,
      _score,
    );
    showProgressMessages(messenger, messages);
  }

  @override
  Widget build(BuildContext context) {
    final titles = Theme.of(context).textTheme;
    return Scaffold(
      appBar: AppBar(title: Text(context.tr('Quiz'))),
      body: ListView(
        padding: const EdgeInsets.all(12),
        children: [
          Text(widget.lesson.title, style: titles.titleLarge),
          for (var i = 0; i < _questions.length; i++) _question(i),
          const SizedBox(height: 12),
          if (!_submitted)
            FilledButton(
              // Disabled until every question has an answer.
              onPressed: _answers.length == _questions.length ? _submit : null,
              child: Text(context.tr('Check my answers')),
            )
          else ...[
            Text(
              context.tr('You got {0} of {1}.', [_score, _questions.length]),
              textAlign: TextAlign.center,
              style: titles.titleLarge,
            ),
            const SizedBox(height: 8),
            OutlinedButton(
              onPressed: () => setState(() {
                _answers.clear();
                _submitted = false;
              }),
              child: Text(context.tr('Try again')),
            ),
          ],
        ],
      ),
    );
  }

  Widget _question(int index) {
    final question = _questions[index];
    return Card(
      child: Padding(
        padding: const EdgeInsets.all(8),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.all(8),
              child: Text(question.question),
            ),
            RadioGroup<int>(
              groupValue: _answers[index],
              onChanged: (option) {
                if (_submitted) return;
                setState(() => _answers[index] = option!);
              },
              child: Column(
                children: [
                  for (var o = 0; o < question.options.length; o++)
                    RadioListTile(
                      value: o,
                      title: Text(question.options[o]),
                      secondary: _mark(index, o),
                    ),
                ],
              ),
            ),
          ],
        ),
      ),
    );
  }

  /// After submitting: a tick on the right answer, a cross on a wrong choice.
  Widget? _mark(int index, int option) {
    if (!_submitted) return null;
    if (option == _questions[index].answer) {
      return Icon(
        Icons.check,
        color: context.colors.primary,
        semanticLabel: context.tr('Right answer'),
      );
    }
    if (option != _answers[index]) return null;
    return Icon(
      Icons.close,
      color: context.colors.error,
      semanticLabel: context.tr('Wrong answer'),
    );
  }
}
