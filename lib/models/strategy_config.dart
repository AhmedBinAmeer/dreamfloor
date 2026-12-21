import 'dart:convert';

/// A strategy the user saved: which kind it is and its settings.
/// The classes that run a strategy arrive in Milestone 6.
class StrategyConfig {
  const StrategyConfig({
    this.id,
    required this.name,
    required this.type,
    required this.params,
    required this.createdAt,
  });

  final int? id; // null until the database has saved it
  final String name;
  final String type; // e.g. "smaCrossover"
  final Map<String, num> params; // e.g. {"fast": 10, "slow": 30}
  final DateTime createdAt;

  factory StrategyConfig.fromJson(Map<String, dynamic> json) {
    return StrategyConfig(
      id: json['id'] as int?,
      name: json['name'] as String,
      type: json['type'] as String,
      // The Map was saved as JSON text in one column.
      params: Map<String, num>.from(
        jsonDecode(json['params'] as String) as Map,
      ),
      createdAt: DateTime.fromMillisecondsSinceEpoch(json['createdAt'] as int),
    );
  }

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'type': type,
    'params': jsonEncode(params),
    'createdAt': createdAt.millisecondsSinceEpoch,
  };
}
