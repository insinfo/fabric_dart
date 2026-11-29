@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/generic_rendering.dart';

void main() {
  runRenderTests(genericRenderingTests);
}
