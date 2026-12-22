/// Turns a strategy into the text inside a QR code and back. Pure Dart.
///
/// A scanned code comes from a stranger, so everything in it is checked.
library;

import 'dart:convert';

import '../models/strategy_config.dart';
import '../strategies/strategy_factory.dart';

const maxNameLength = 40;

String encodeStrategy(StrategyConfig s) => jsonEncode({
  'app': 'dreamfloor',
  'v': 1,
  'name': s.name,
  'type': s.type,
  'params': s.params,
});

/// Throws [FormatException], with a message for the user, if [code] is not a
/// strategy this app can run.
StrategyConfig decodeStrategy(String code, DateTime now) {
  const notOurs = FormatException('This is not a Dreamfloor strategy code.');
  if (code.length > 1000) throw notOurs;
  final Object? data;
  try {
    data = jsonDecode(code);
  } on FormatException {
    throw notOurs;
  }
  if (data is! Map || data['app'] != 'dreamfloor' || data['v'] != 1) {
    throw notOurs;
  }
  final name = data['name'];
  final type = data['type'];
  final params = data['params'];
  if (name is! String ||
      name.trim().isEmpty ||
      name.trim().length > maxNameLength ||
      !StrategyFactory.types.containsKey(type) ||
      params is! Map) {
    throw notOurs;
  }

  // Exactly the settings this type has, each a whole number in range.
  final specs = StrategyFactory.parametersOf(type as String);
  if (params.length != specs.length) throw notOurs;
  final checked = <String, num>{};
  for (final spec in specs) {
    final value = params[spec.key];
    if (value is! int || value < spec.min || value > spec.max) throw notOurs;
    checked[spec.key] = value;
  }
  final problem = StrategyFactory.validate(type, checked);
  if (problem != null) throw FormatException(problem);

  return StrategyConfig(
    name: name.trim(),
    type: type,
    params: checked,
    createdAt: now,
  );
}

/// [name], or "name (2)" and so on, so that nothing saved is overwritten.
String freeName(String name, Iterable<String> taken) {
  var result = name;
  for (var i = 2; taken.contains(result); i++) {
    result = '$name ($i)';
  }
  return result;
}
