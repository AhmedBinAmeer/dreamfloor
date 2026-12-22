import 'package:flutter/material.dart';
import 'package:provider/provider.dart';

import '../../l10n/translations.dart';
import '../../app/theme.dart';
import '../../models/journal_entry.dart';
import '../../models/order.dart';
import '../../viewmodels/journal_view_model.dart';
import 'empty_state.dart';
import 'formatters.dart';

const _moodNames = {
  Mood.confident: 'Confident',
  Mood.calm: 'Calm',
  Mood.unsure: 'Unsure',
  Mood.fearful: 'Fearful',
  Mood.greedy: 'Greedy',
};

/// Opens the note of one trade for writing or changing.
void openJournal(BuildContext context, Order order) {
  if (order.id == null) return; // not saved yet
  showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (context) => _JournalSheet(order: order),
  );
}

String _describe(BuildContext context, Order order) => context.tr(
  order.side == OrderSide.buy ? 'Bought {0} on {1}' : 'Sold {0} on {1}',
  [coinName(order.symbol), formatDate(order.createdAt)],
);

/// Reality Check's review of the journal: how often each mood came up, then
/// the notes, newest trade first.
class JournalSection extends StatelessWidget {
  const JournalSection({super.key, required this.orders});

  final List<Order> orders; // the trade history, newest first

  @override
  Widget build(BuildContext context) {
    final journal = context.watch<JournalViewModel>();
    final written = [
      for (final order in orders)
        if (journal.entry(order.id) != null) order,
    ];
    if (written.isEmpty) {
      return EmptyState(
        icon: Icons.edit_note,
        message: context.tr('Tap a trade in the history to note how you felt.'),
      );
    }

    // A Map from mood to the number of trades made in that mood.
    final counts = <Mood, int>{};
    for (final order in written) {
      final mood = journal.entry(order.id)!.mood;
      counts[mood] = (counts[mood] ?? 0) + 1;
    }

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Wrap(
          spacing: 8,
          children: [
            for (final MapEntry(:key, :value) in counts.entries)
              Chip(label: Text('${context.tr(_moodNames[key]!)}: $value')),
          ],
        ),
        for (final order in written)
          Card(
            color: context.colors.surfaceContainer,
            child: ListTile(
              onTap: () => openJournal(context, order),
              title: Text(_describe(context, order)),
              subtitle: Text(
                [
                  context.tr(_moodNames[journal.entry(order.id)!.mood]!),
                  if (journal.entry(order.id)!.note.isNotEmpty)
                    journal.entry(order.id)!.note,
                ].join(' - '),
              ),
            ),
          ),
      ],
    );
  }
}

class _JournalSheet extends StatefulWidget {
  const _JournalSheet({required this.order});

  final Order order;

  @override
  State<_JournalSheet> createState() => _JournalSheetState();
}

class _JournalSheetState extends State<_JournalSheet> {
  late final _saved = context.read<JournalViewModel>().entry(widget.order.id);
  late Mood _mood = _saved?.mood ?? Mood.calm;
  late final _note = TextEditingController(text: _saved?.note ?? '');

  @override
  void dispose() {
    _note.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final journal = context.read<JournalViewModel>();
    final id = widget.order.id!;

    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        16,
        16,
        16,
        16 + MediaQuery.viewInsetsOf(context).bottom,
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            _describe(context, widget.order),
            style: Theme.of(context).textTheme.titleLarge,
          ),
          const SizedBox(height: 8),
          Text(context.tr('How did you feel?')),
          // Wrap moves chips to the next line when there is no room.
          Wrap(
            spacing: 8,
            children: [
              for (final mood in Mood.values)
                ChoiceChip(
                  label: Text(context.tr(_moodNames[mood]!)),
                  selected: _mood == mood,
                  onSelected: (_) => setState(() => _mood = mood),
                ),
            ],
          ),
          TextField(
            key: const Key('note'),
            controller: _note,
            maxLength: 200,
            maxLines: 3,
            minLines: 1,
            textCapitalization: TextCapitalization.sentences,
            decoration: InputDecoration(
              labelText: context.tr('Why this trade?'),
            ),
          ),
          FilledButton(
            onPressed: () {
              journal.save(
                JournalEntry(orderId: id, mood: _mood, note: _note.text.trim()),
              );
              Navigator.pop(context);
            },
            child: Text(context.tr('Save note')),
          ),
          if (_saved != null)
            TextButton(
              onPressed: () {
                journal.delete(id);
                Navigator.pop(context);
              },
              child: Text(context.tr('Remove note')),
            ),
        ],
      ),
    );
  }
}
