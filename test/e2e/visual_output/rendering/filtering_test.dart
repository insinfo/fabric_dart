@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/filtering.dart';

void main() {
  runRenderTests(colorFilteringTests);
}
