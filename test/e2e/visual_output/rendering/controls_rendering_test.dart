@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/controls_rendering.dart';

void main() {
  runRenderTests(controlsRenderingTests);
}
