// Reads coverage/lcov.info (written by `flutter test --coverage`) and prints
// the overall line coverage and the coverage of the main lib/ folders.
//
//   dart run docs/report/scripts/coverage_summary.dart
// A command-line tool: printing to the terminal is its job.
// ignore_for_file: avoid_print

import 'dart:io';

void main() {
  final file = File('coverage/lcov.info');
  if (!file.existsSync()) {
    stderr.writeln('coverage/lcov.info not found: run flutter test --coverage');
    exit(1);
  }
  // lcov: "SF:<file>" starts a file, "LF:" lines found, "LH:" lines hit.
  final found = <String, int>{};
  final hit = <String, int>{};
  String? current;
  for (final line in file.readAsLinesSync()) {
    if (line.startsWith('SF:')) {
      current = line.substring(3).replaceAll('\\', '/');
    } else if (line.startsWith('LF:') && current != null) {
      found[current] = int.parse(line.substring(3));
    } else if (line.startsWith('LH:') && current != null) {
      hit[current] = int.parse(line.substring(3));
    }
  }

  String percent(int h, int f) =>
      f == 0 ? '-' : '${(h * 100 / f).toStringAsFixed(1)}%';

  var allFound = 0, allHit = 0;
  for (final f in found.keys) {
    allFound += found[f]!;
    allHit += hit[f] ?? 0;
  }
  print('Files measured: ${found.length}');
  print(
    'Overall line coverage: ${percent(allHit, allFound)} '
    '($allHit of $allFound lines)',
  );
  print('');
  print('Folder         Coverage   Lines hit / found');
  for (final folder in [
    'engine',
    'strategies',
    'services',
    'repositories',
    'viewmodels',
    'models',
    'adapters',
    'views',
  ]) {
    var f = 0, h = 0;
    for (final file in found.keys) {
      if (file.contains('lib/$folder/')) {
        f += found[file]!;
        h += hit[file] ?? 0;
      }
    }
    print('${folder.padRight(14)} ${percent(h, f).padLeft(8)}   $h / $f');
  }
}
