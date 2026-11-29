@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/global_composite_operation.dart';

void main() {
  runRenderTests(globalCompositeOperationTests);
}
