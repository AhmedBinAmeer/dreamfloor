/// How the trader felt when making a trade.
enum Mood { confident, calm, unsure, fearful, greedy }

/// The user's own note about one filled order.
class JournalEntry {
  const JournalEntry({
    required this.orderId,
    required this.mood,
    this.note = '',
  });

  final int orderId;
  final Mood mood;
  final String note;

  factory JournalEntry.fromJson(Map<String, dynamic> json) {
    return JournalEntry(
      orderId: json['orderId'] as int,
      mood: Mood.values.byName(json['mood'] as String),
      note: json['note'] as String,
    );
  }
}
