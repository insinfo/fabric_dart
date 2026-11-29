// Port of packages/e2e/tests/template/index.spec.ts (browser app:
// app.dart). Template to copy when porting a spec, see
// test/e2e/support/README.md.
@TestOn('vm')
library;

import '../support/e2e.dart';

void main() {
  e2eSetup('template');

  e2eTest('TEST NAME', (page, canvasUtil) async {
    // note that `textbox` correlates to the returned key in `app.dart` => `beforeAll`
    // ignore: unused_local_variable
    final textboxUtil = ObjectUtil(page, 'textbox');
    // write the test
  });
}
