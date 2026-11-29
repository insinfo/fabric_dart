// Runs the cases of `testcases/text.ts`.
@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/text.dart';

void main() {
  runRenderTests(textRenderingTests);
}
