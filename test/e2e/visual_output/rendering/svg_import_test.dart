@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/svg_import.dart';

void main() {
  runRenderTests(svgImportTests);
}
