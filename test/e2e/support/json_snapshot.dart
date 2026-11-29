// VM side: Playwright `expect(JSON.stringify(value, null, 2))
// .toMatchSnapshot({ name })` (text snapshots, e.g. `*.events.json`).
//
// * Golden: `test/e2e/<app id>/snapshots/<name>` (upstream files), overridden
//   by `test/e2e/<app id>/snapshots_local/<name>` when present (see
//   doc/E2E_PLAN.md).
// * Comparison: exact string equality (Playwright's text comparator).
// * On failure the actual text is written to
//   `.dart_tool/e2e/failures/<app id>/<name>` (path printed in the failure,
//   with the first differing line). `E2E_SAVE_ALL=1` writes it for passing
//   comparisons too (in an `upstreamTest`: `failures/upstream/<app id>/`).
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import 'package:test/test.dart';

import 'build.dart';
import 'e2e.dart' show e2eAppId, isUpstreamRun;
import 'snapshot.dart' show goldenPath;

/// JS `JSON.stringify(value, null, indent)` for JSON-decoded values (what
/// `page.call`/`executeInBrowser` return): integral doubles are written
/// without `.0`, as JS numbers.
String jsonStringify(Object? value, {int indent = 2}) =>
    JsonEncoder.withIndent(' ' * indent).convert(_jsNumbers(value));

Object? _jsNumbers(Object? value) {
  if (value is double && value.isFinite && value == value.truncateToDouble()) {
    return value.toInt();
  }
  if (value is Map) {
    return {for (final e in value.entries) '${e.key}': _jsNumbers(e.value)};
  }
  if (value is List) return [for (final v in value) _jsNumbers(v)];
  return value;
}

/// TS `expect(text, reason).toMatchSnapshot({ name })` for a string.
void expectMatchesTextSnapshot(String text, String name, {String? reason}) {
  final appId = e2eAppId;
  final goldenRel = goldenPath(appId, name);
  final golden = File('${packageRoot()}/$goldenRel');
  final failDir =
      '${e2eOutDir()}/failures/${isUpstreamRun ? 'upstream/$appId' : appId}';
  void writeActual() {
    Directory(failDir).createSync(recursive: true);
    File('$failDir/$name').writeAsStringSync(text);
  }

  final prefix = reason != null ? '$reason: ' : '';
  if (!golden.existsSync()) {
    writeActual();
    fail('${prefix}snapshot "$goldenRel" does not exist; actual written to '
        '$failDir/$name');
  }
  final expected = golden.readAsStringSync().replaceAll('\r\n', '\n');
  if (Platform.environment['E2E_SAVE_ALL'] == '1') writeActual();
  if (Platform.environment['E2E_VERBOSE'] == '1') {
    print('[snapshot] $goldenRel: ${expected == text ? 'equal' : 'different'}');
  }
  if (expected == text) return;
  writeActual();
  final a = text.split('\n'), e = expected.split('\n');
  var line = 0;
  while (line < a.length && line < e.length && a[line] == e[line]) {
    line++;
  }
  fail('${prefix}snapshot "$goldenRel" does not match (first difference at '
      'line ${line + 1}: expected '
      '${line < e.length ? jsonEncode(e[line]) : '<end>'}, got '
      '${line < a.length ? jsonEncode(a[line]) : '<end>'}; '
      '${a.length} vs ${e.length} lines; actual written to $failDir/$name)');
}

/// TS `expect(JSON.stringify(value, null, 2), reason).toMatchSnapshot({ name })`.
void expectMatchesJsonSnapshot(Object? value, String name, {String? reason}) =>
    expectMatchesTextSnapshot(jsonStringify(value), name, reason: reason);
