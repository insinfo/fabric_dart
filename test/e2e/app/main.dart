// Runs in the BROWSER: entry point of the e2e interaction app
// (`index.html?test=<id>`). Port of the page side of setup/setupApp.ts:
// replaces `body` with the test's `index.html` (if any), runs the test's
// `index.ts` port (`app.dart` → `setup()`) and installs the JS bridge used by
// the VM side (test/e2e/support).
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'registry.dart';
import 'test.dart';

void main() {
  final id = Uri.base.queryParameters['test'];
  final app = e2eApps[id];
  if (app == null) {
    globalContext['__e2eError'] =
        'Unknown e2e app "$id": register it in test/e2e/app/registry.dart'.toJS;
    return;
  }
  final html = app.html;
  if (html != null) {
    final parsed = web.DOMParser().parseFromString(html.toJS, 'text/html');
    web.document.body!.innerHTML = parsed.body!.innerHTML;
  }
  registerBuiltinCommands();
  app.setup();
  installBridge();
}
