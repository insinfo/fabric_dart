@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/resize_filter.dart';

void main() {
  runRenderTests(resizeFilterTests);
}
