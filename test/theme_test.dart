import 'dart:math';

import 'package:dreamfloor/app/theme.dart';
import 'package:flutter/material.dart';
import 'package:flutter_test/flutter_test.dart';

/// WCAG contrast ratio of two colours: 4.5 or more is easy to read.
double contrast(Color a, Color b) {
  final l1 = a.computeLuminance(), l2 = b.computeLuminance();
  return (max(l1, l2) + 0.05) / (min(l1, l2) + 0.05);
}

void main() {
  // Every screen takes its colours from these pairs, so checking them
  // checks the text on every screen in both themes.
  for (final entry in {
    'light': AppTheme.light,
    'dark': AppTheme.dark,
  }.entries) {
    test('the ${entry.key} theme is easy to read', () {
      final c = entry.value.colorScheme;
      final backgrounds = {
        'background': c.surface,
        'card': c.surfaceContainer,
        'raised card': c.surfaceContainerHigh,
      };
      final texts = {
        'text': c.onSurface,
        'muted text': c.onSurfaceVariant,
        'profit': c.primary,
        'loss': c.error,
        'highlight': c.secondary,
      };
      for (final bg in backgrounds.entries) {
        for (final text in texts.entries) {
          expect(
            contrast(text.value, bg.value),
            greaterThanOrEqualTo(4.5),
            reason: '${text.key} on ${bg.key}',
          );
        }
      }
      // Button labels.
      expect(contrast(c.onPrimary, c.primary), greaterThanOrEqualTo(4.5));
      expect(contrast(c.onSecondary, c.secondary), greaterThanOrEqualTo(4.5));
      expect(contrast(c.onError, c.error), greaterThanOrEqualTo(4.5));
    });
  }
}
