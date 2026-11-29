@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/to_data_url.dart';

void main() {
  runRenderTests(dataURLExports);
}
