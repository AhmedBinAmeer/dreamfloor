import 'package:flutter/widgets.dart';

import 'urdu.dart';

// Invisible Unicode marks that keep a piece of text together.
const _isolate = '\u2068'; // direction taken from its own first letter
const _leftToRight = '\u2066';
const _endIsolate = '\u2069';

/// `context.tr('Cancel')` gives the text in the app's current language.
extension Translations on BuildContext {
  /// [values] replace {0}, {1}... Text without a translation stays English.
  String tr(String english, [List<Object?> values = const []]) {
    // Reading the locale here makes the widget rebuild when it changes.
    final isUrdu = Localizations.maybeLocaleOf(this)?.languageCode == 'ur';
    if (!isUrdu) return fill(english, values);
    // Each value is isolated, or right-to-left text would move its sign.
    return fill(urdu[english] ?? english, [
      for (final value in values) '$_isolate$value$_endIsolate',
    ]);
  }

  /// For a number with its sign or unit: keeps "+4.96%" in that order inside
  /// Urdu text. In English it changes nothing.
  String ltr(String text) =>
      Localizations.maybeLocaleOf(this)?.languageCode == 'ur'
      ? '$_leftToRight$text$_endIsolate'
      : text;
}

String fill(String text, List<Object?> values) => text.replaceAllMapped(
  RegExp(r'\{(\d)\}'),
  (match) => '${values[int.parse(match[1]!)]}',
);
