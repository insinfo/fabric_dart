// Runs the cases of `testcases/text-path.ts`.
@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/text_path.dart';

void main() {
  runRenderTests(textPathTests);
}
