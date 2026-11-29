// Port of packages/e2e/tests/template-with-node/index.spec.ts (browser app:
// app.dart).
@TestOn('vm')
library;

import '../support/e2e.dart';

void main() {
  e2eSetup('template_with_node');

  e2eTest('TEST NAME', (page, canvasUtil) async {
    await step('browser', () async {
      expectMatchesSnapshot(await canvasUtil.screenshot(), 'textbox.png',
          maxDiffPixelRatio: 0.05, reason: 'browser snapshot');
    });

    // PORT NOTE: the upstream 'node' step renders `common.ts` with
    // node-canvas (`createNodeSnapshot`) and compares it with the browser
    // golden. Dart has no node target (the port is browser only), so the
    // step does not exist here.
  });
}
