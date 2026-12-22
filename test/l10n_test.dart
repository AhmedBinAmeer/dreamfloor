import 'dart:io';

import 'package:dreamfloor/l10n/translations.dart';
import 'package:dreamfloor/l10n/urdu.dart';
import 'package:flutter_test/flutter_test.dart';

/// The English keys written inside the context.tr(...) calls of one file.
Iterable<String> keysIn(String source) sync* {
  // Text in single quotes, or in double quotes.
  final literal = RegExp(
    r"'((?:\\.|[^'\\])*)'"
    r'|"((?:\\.|[^"\\])*)"',
  );
  for (final call in RegExp(r'context\.tr\(').allMatches(source)) {
    // Read up to the end of the first argument.
    var depth = 0;
    var i = call.end;
    String? quote;
    for (; i < source.length; i++) {
      final c = source[i];
      if (quote != null) {
        if (c == r'\') i++;
        if (c == quote) quote = null;
      } else if (c == "'" || c == '"') {
        quote = c;
      } else if ('([{'.contains(c)) {
        depth++;
      } else if (')]}'.contains(c)) {
        if (depth == 0) break;
        depth--;
      } else if (c == ',' && depth == 0) {
        break;
      }
    }
    // Two literals next to each other are one string.
    var text = '';
    var end = -1;
    final argument = source.substring(call.end, i);
    for (final m in literal.allMatches(argument)) {
      final part = (m[1] ?? m[2])!
          .replaceAll(r"\'", "'")
          .replaceAll(r'\n', '\n');
      if (end >= 0 && argument.substring(end, m.start).trim().isNotEmpty) {
        yield text;
        text = '';
      }
      text += part;
      end = m.end;
    }
    if (end >= 0) yield text;
  }
}

Set<String> placeholders(String text) => {
  for (final m in RegExp(r'\{\d\}').allMatches(text)) m[0]!,
};

void main() {
  test('every text on screen has an Urdu translation', () {
    final missing = <String>[];
    for (final file in Directory('lib/views').listSync(recursive: true)) {
      if (file is! File || !file.path.endsWith('.dart')) continue;
      for (final key in keysIn(file.readAsStringSync())) {
        if (!urdu.containsKey(key)) missing.add('${file.path}: $key');
      }
    }
    expect(missing, isEmpty);
  });

  test('a translation keeps the same places for values', () {
    for (final entry in urdu.entries) {
      expect(
        placeholders(entry.value),
        placeholders(entry.key),
        reason: entry.key,
      );
    }
  });

  test('values are put into their places', () {
    expect(fill('{1} of {0}', [3, 'two']), 'two of 3');
  });
}
