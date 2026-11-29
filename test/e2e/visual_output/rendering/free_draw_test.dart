@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/free_draw.dart';

void main() {
  runRenderTests(freedrawTests);
}
