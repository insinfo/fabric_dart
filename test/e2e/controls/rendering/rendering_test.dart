// Port of packages/e2e/tests/controls/rendering/index.spec.ts
// (browser app: app.dart).
@TestOn('vm')
library;

import 'dart:convert';
import 'dart:io';

import '../../support/e2e.dart';

Map<String, dynamic> _readJson(String name) =>
    jsonDecode(File('test/e2e/controls/rendering/$name').readAsStringSync())
        as Map<String, dynamic>;

// Playwright sanitizes snapshot names (`skewY, flipX, padding of 0 ...` →
// `skewY-flipX-padding-of-0-...`); the golden files carry the sanitized name.
String _sanitize(String name) =>
    name.replaceAll(RegExp(r'[^A-Za-z0-9.]+'), '-');

void main() {
  e2eSetup('controls/rendering');

  e2eTest('control box rendering', (page, canvasUtil) async {
    final data = _readJson('data.json');
    final data2 = _readJson('data2.json');
    final cases = [
      (data: data, title: 'skewY, flipX'),
      (data: data2, title: 'skewY'),
    ]
        .expand((c) => [0, 10].expand((padding) => [0, 10, 20, 30].map(
              (objectPadding) => (
                data: c.data,
                title: c.title,
                padding: padding,
                objectPadding: objectPadding,
                name: '${c.title}, padding of $padding and object padding of '
                    '$objectPadding',
              ),
            )))
        .toList();

    // promiseSequence: one step after the other.
    for (final c in cases) {
      await step(c.name, () async {
        await canvasUtil.executeInBrowser('renderControlBoxes', {
          'data': c.data,
          'padding': c.padding,
          'objectPadding': c.objectPadding,
        });
        expectMatchesSnapshot(
            await canvasUtil.screenshot(), _sanitize('${c.name}.png'));
      });
    }
  });
}
