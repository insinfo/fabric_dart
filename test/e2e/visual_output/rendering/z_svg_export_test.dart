@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/z_svg_export.dart';

void main() {
  runRenderTests(zSvgExport);
}
