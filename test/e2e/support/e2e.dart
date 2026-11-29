// VM side of the e2e interaction harness (`dart test -p vm test/e2e`).
// Port of packages/e2e/fixtures/base.ts, setup/setupApp.ts and the
// playwright.config.ts settings that matter (Chrome, viewport 900x700,
// deviceScaleFactor 1, maxDiffPixelRatio 0.02). See README.md.
//
// ```dart
// @TestOn('vm')
// library;
//
// import '../../support/e2e.dart';
//
// void main() {
//   e2eSetup('selection/stale_state'); // folder under test/e2e
//   e2eTest('test title', (page, canvasUtil) async {
//     await step('select', () async { ... });
//     expectMatchesSnapshot(await canvasUtil.screenshot(), 'x.png');
//   });
// }
// ```
@TestOn('vm')
library;

import 'dart:async';
import 'dart:io';

import 'package:puppeteer/puppeteer.dart' as pp;
import 'package:test/test.dart';

import 'build.dart';
import 'canvas_util.dart';
import 'page.dart';
import 'server.dart';
import 'snapshot.dart';

export 'package:test/test.dart';

export 'build.dart' show packageRoot, e2eOutDir;
export 'canvas_util.dart';
export 'json_snapshot.dart';
export 'object_util.dart';
export 'page.dart';
export 'snapshot.dart'
    show expectSameBytes, compareWithSnapshot, goldenPath, RgbaImage;

/// Default Chrome (never downloads Chromium). Override with
/// `CHROME_EXECUTABLE` or `PUPPETEER_EXECUTABLE_PATH`.
const String defaultChromePath =
    r'C:\Program Files\Google\Chrome\Application\chrome.exe';

/// Effective Playwright viewport: playwright.config.ts sets `use.viewport`
/// 900x700, but the chromium project spreads `devices['Desktop Chrome']`
/// (1280x720, deviceScaleFactor 1) over it.
const int viewportWidth = 1280;
const int viewportHeight = 720;

String? _appId;

/// Id of the current test file's app (folder under test/e2e).
String get e2eAppId =>
    _appId ?? (throw StateError('call e2eSetup(<app id>) first'));

class _Env {
  _Env(this.server, this.browser);
  final HttpServer server;
  final pp.Browser browser;
  String get origin => 'http://127.0.0.1:${server.port}';
}

Future<_Env>? _env;

Future<_Env> _startEnv() async {
  await ensureAppCompiled();
  final server = await startE2EServer();
  final browser = await pp.puppeteer.launch(
    executablePath: Platform.environment['CHROME_EXECUTABLE'] ??
        Platform.environment['PUPPETEER_EXECUTABLE_PATH'] ??
        defaultChromePath,
    headless: Platform.environment['E2E_HEADFUL'] != '1',
    defaultViewport: pp.DeviceViewport(
        width: viewportWidth, height: viewportHeight, deviceScaleFactor: 1),
    args: const ['--hide-scrollbars', '--mute-audio'],
  );
  return _Env(server, browser);
}

/// Declares the app (`test/e2e/<appId>/app.dart`, registered in
/// `test/e2e/app/registry.dart`) used by the following [e2eTest]s and closes
/// the browser/server after the file.
void e2eSetup(String appId) {
  _appId = appId;
  tearDownAll(() async {
    final env = _env;
    _env = null;
    if (env == null) return;
    final _Env e;
    try {
      e = await env;
    } catch (_) {
      return; // already reported by the test that started it
    }
    await e.browser.close();
    await e.server.close(force: true);
  });
}

/// TS `test(name, async ({ page, canvasUtil }) => ...)` with the `page`
/// fixture of fixtures/base.ts: new browser context and page per test, app
/// loaded with `?test=<appId>`, `before*` callbacks awaited, `after*`
/// callbacks run after the body.
///
/// [timeout] defaults to 2 minutes (the first test of a file may compile the
/// app and launch Chrome).
void e2eTest(
  String name,
  FutureOr<void> Function(E2EPage page, CanvasUtil canvasUtil) body, {
  Object? skip,
  Timeout? timeout,
}) {
  final appId = e2eAppId;
  test(name,
      () => _runInNewPage((raw, origin) => openApp(raw, origin, appId), body),
      skip: skip, timeout: timeout ?? const Timeout(Duration(minutes: 2)));
}

/// DIAGNOSTIC ONLY (golden policy, doc/E2E_PLAN.md): runs [body] (the same
/// body as the Dart [e2eTest]) against the upstream fabric.js build
/// (`referencies/fabric.js/dist/index.min.js`, local only) on
/// `test/e2e/app/upstream.html`. [jsApp] is the TS `index.ts` with types
/// stripped (`fabric.*` namespace) plus the spec closures registered with
/// `registerCanvasCommand`/`registerObjectCommand`/`registerCommand` under
/// the same names as the Dart `app.dart` (see upstream_harness.js).
///
/// Snapshot comparisons inside [body] compare the upstream output with the
/// goldens; artifacts go to `.dart_tool/e2e/failures/upstream/<appId>/`
/// (use `E2E_SAVE_ALL=1` to get the JS output for a `snapshots_local`
/// golden). Never commit tests using it.
void upstreamTest(
  String name,
  String jsApp,
  FutureOr<void> Function(E2EPage page, CanvasUtil canvasUtil) body, {
  Timeout? timeout,
}) {
  test(
      '[upstream] $name',
      () => runZoned(
          () => _runInNewPage(
              (raw, origin) => openUpstreamApp(raw, origin, jsApp), body),
          zoneValues: {#e2eUpstream: true}),
      timeout: timeout ?? const Timeout(Duration(minutes: 2)));
}

/// Whether the current code runs inside [upstreamTest].
bool get isUpstreamRun => Zone.current[#e2eUpstream] == true;

Future<void> _runInNewPage(
  Future<E2EPage> Function(pp.Page raw, String origin) open,
  FutureOr<void> Function(E2EPage page, CanvasUtil canvasUtil) body,
) async {
  final env = await (_env ??= _startEnv());
  final context = await env.browser.createIncognitoBrowserContext();
  try {
    final raw = await context.newPage();
    raw.onConsole.listen((msg) {
      if (msg.type == pp.ConsoleMessageType.error ||
          msg.type == pp.ConsoleMessageType.warning) {
        print('[browser ${msg.type.name}] ${msg.text}');
      }
    });
    raw.onError.listen((e) => print('[browser pageerror] $e'));
    final page = await open(raw, env.origin);
    try {
      await body(page, CanvasUtil(page));
    } finally {
      await raw.evaluate<String>('() => globalThis.__e2e.teardown()');
    }
  } finally {
    await context.close();
  }
}

/// setup/setupApp.ts: loads the app page and awaits its setup tasks.
Future<E2EPage> openApp(pp.Page raw, String origin, String appId) async {
  await raw.goto(
      '$origin/test/e2e/app/index.html?test=${Uri.encodeQueryComponent(appId)}',
      wait: pp.Until.load);
  await raw.waitForFunction(
      '() => globalThis.__e2e !== undefined || '
      'globalThis.__e2eError !== undefined',
      timeout: const Duration(seconds: 30));
  final error = await raw.evaluate<String?>('() => globalThis.__e2eError');
  if (error != null) throw StateError(error);
  await raw.evaluate<String>('() => globalThis.__e2e.setup()');
  return E2EPage(raw);
}

/// [openApp] for the upstream build (see [upstreamTest]).
Future<E2EPage> openUpstreamApp(
    pp.Page raw, String origin, String jsApp) async {
  await raw.goto('$origin/test/e2e/app/upstream.html', wait: pp.Until.load);
  await raw.addScriptTag(content: jsApp);
  await raw.evaluate<String>('() => globalThis.__e2e.setup()');
  return E2EPage(raw);
}

/// Playwright `test.step(title, body)`.
Future<T> step<T>(String title, FutureOr<T> Function() body) async {
  try {
    return await body();
  } catch (_) {
    print('step "$title" failed');
    rethrow;
  }
}

/// TS `expect(png, reason).toMatchSnapshot({ name, maxDiffPixelRatio })`
/// against `test/e2e/<appId>/snapshots[_local]/<name>`.
void expectMatchesSnapshot(List<int> png, String name,
        {double maxDiffPixelRatio = 0.02, String? reason}) =>
    expectMatchesSnapshotOf(e2eAppId, png, name,
        maxDiffPixelRatio: maxDiffPixelRatio,
        reason: reason,
        artifactsDir: isUpstreamRun ? 'upstream/$e2eAppId' : e2eAppId);
