// Runs the cases of `testcases/textWithClipPath.ts`.
@TestOn('browser')
library;

import 'package:test/test.dart';

import 'render_case.dart';
import 'testcases/text_with_clip_path.dart';

void main() {
  runRenderTests([selectedTextWithClipPath]);
}
