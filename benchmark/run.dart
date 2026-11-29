// Benchmark runner (Dart VM): fabric_dart (dart2js -O4 / -O2) vs upstream
// fabric.js 7.5.0-beta.1 (test/assets/upstream_fabric/index.min.js).
//
//   dart run benchmark/run.dart [options]
//
// Compiles benchmark/web/dart_bench.dart and dart_startup.dart, serves the
// package root, opens every page in a fresh Chrome (puppeteer) and prints /
// writes benchmark/results/<stamp>.json and .md. See benchmark/README.md.
//
// Options:
//   --runs N            full runs (default 3)
//   --scale X           iteration multiplier passed to the pages (default 1)
//   --only a,b          scenario id prefixes (default all)
//   --targets list      subset of dartO4,dartO2,js (default all)
//   --startup-loads N   cold page loads per target for the startup scenario
//                       (default 15, 0 skips it)
//   --headful           also run 1 extra run with a visible window
//   --skip-build        reuse benchmark/build/*.js
//   --no-gc             do not call gc() before the iterations (gc=0)
//   --profile ID        CPU-profile scenario ID (prefix) on dart (-O4
//                       --no-minify) and js, print the top self-time functions
//   --chrome PATH       Chrome executable (default: CHROME_EXECUTABLE or the
//                       standard Windows install path)
import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math' as math;
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:puppeteer/protocol/profiler.dart' show ProfileNode;
import 'package:puppeteer/puppeteer.dart' as pp;
import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';

import '../test/support/pixelmatch.dart';

const _defaultChrome = r'C:\Program Files\Google\Chrome\Application\chrome.exe';

/// Target name → page path (relative to the server root).
const Map<String, String> _benchPages = {
  'dartO4': 'benchmark/web/dart.html?build=O4',
  'dartO2': 'benchmark/web/dart.html?build=O2',
  'js': 'benchmark/web/js.html',
};
const Map<String, String> _startupPages = {
  'dartO4': 'benchmark/web/startup_dart.html?build=O4',
  'dartO2': 'benchmark/web/startup_dart.html?build=O2',
  'js': 'benchmark/web/startup_js.html',
};

late String root;
late String chromePath;

Future<void> main(List<String> argv) async {
  final args = _Args(argv);
  root = _packageRoot();
  chromePath = args.value('chrome') ??
      Platform.environment['CHROME_EXECUTABLE'] ??
      _defaultChrome;
  final runs = int.parse(args.value('runs') ?? '3');
  final scale = args.value('scale') ?? '1';
  final only = args.value('only') ?? '';
  final targets = (args.value('targets') ?? 'dartO4,dartO2,js').split(',');
  final startupLoads = int.parse(args.value('startup-loads') ?? '15');
  final profile = args.value('profile');

  if (!args.flag('skip-build')) {
    await _build(profileBuild: profile != null);
  }
  final server = await _startServer();
  final origin = 'http://127.0.0.1:${server.port}';
  try {
    if (profile != null) {
      await _profile(origin, profile, scale);
      return;
    }
    final env = await _environment(origin);
    stdout.writeln(
        'Environment: ${const JsonEncoder.withIndent('  ').convert(env)}');
    final sizes = _bundleSizes();

    final allRuns = <Map<String, dynamic>>[];
    final totalRuns = runs + (args.flag('headful') ? 1 : 0);
    for (var r = 0; r < totalRuns; r++) {
      final headful = r >= runs;
      // rotate the order of the targets to spread drift (thermal, etc.)
      final order = [
        for (var i = 0; i < targets.length; i++)
          targets[(i + r) % targets.length]
      ];
      final run = <String, dynamic>{
        'run': r + 1,
        'headful': headful,
        'order': order,
        'results': <String, dynamic>{},
      };
      for (final t in order) {
        stdout.writeln('\n[run ${r + 1}${headful ? ' headful' : ''}] $t ...');
        final res = await _runBenchPage(origin, t,
            scale: scale,
            only: only,
            headful: headful,
            withArtifacts: r == 0,
            noGc: args.flag('no-gc'));
        run['results'][t] = res;
      }
      allRuns.add(run);
    }

    Map<String, dynamic>? startup;
    if (startupLoads > 0) {
      startup = {
        for (final t in targets) t: await _runStartup(origin, t, startupLoads)
      };
    }

    final report = _buildReport(env, sizes, allRuns, startup, targets);
    final stamp = _stamp();
    final outDir = Directory('$root/benchmark/results')
      ..createSync(recursive: true);
    // PNG samples and JSON/SVG dumps (large): benchmark/build/artifacts/<stamp>
    _writeArtifacts(
        allRuns.first, '$root/benchmark/build/artifacts/$stamp', report);
    // samples/dumps are big: keep them only in the artifacts folder
    for (final run in allRuns) {
      for (final res in (run['results'] as Map).values) {
        (res as Map).remove('samples');
        res.remove('dumps');
      }
    }
    File('${outDir.path}/$stamp.md').writeAsStringSync(report.markdown);
    File('${outDir.path}/$stamp.json')
        .writeAsStringSync(const JsonEncoder.withIndent(' ').convert(_clean({
      'environment': env,
      'bundleSizes': sizes,
      'runs': allRuns,
      'startup': startup,
      'summary': report.summary,
      'equivalence': report.equivalence,
    })));
    stdout.writeln('\n${report.markdown}');
    stdout.writeln('Written benchmark/results/$stamp.{json,md}');
  } finally {
    await server.close(force: true);
  }
}

// ------------------------------------------------------------------ build
Future<void> _build({required bool profileBuild}) async {
  final out = Directory('$root/benchmark/build')..createSync(recursive: true);
  final jobs = <List<String>>[
    ['dart_bench', 'O4'],
    ['dart_bench', 'O2'],
    ['dart_startup', 'O4'],
    ['dart_startup', 'O2'],
    if (profileBuild) ['dart_bench', 'prof'],
  ];
  for (final job in jobs) {
    final opt = job[1] == 'prof' ? 'O4' : job[1];
    final dst = '${out.path}/${job[0]}.${job[1]}.js';
    stdout.writeln('[build] dart compile js -$opt ${job[0]}.dart → $dst');
    final sw = Stopwatch()..start();
    final res = await Process.run(
      Platform.resolvedExecutable,
      [
        'compile',
        'js',
        '-$opt',
        if (job[1] == 'prof') '--no-minify',
        'benchmark/web/${job[0]}.dart',
        '-o',
        dst,
      ],
      workingDirectory: root,
    );
    if (res.exitCode != 0) {
      throw StateError('dart compile js failed:\n${res.stdout}\n${res.stderr}');
    }
    stdout.writeln('[build] done in ${sw.elapsed.inSeconds}s');
  }
}

Map<String, dynamic> _bundleSizes() {
  Map<String, int> size(String path) {
    final bytes = File('$root/$path').readAsBytesSync();
    return {
      'raw': bytes.length,
      'gzip': GZipCodec(level: 9).encode(bytes).length,
    };
  }

  return {
    'upstream index.min.js': size('test/assets/upstream_fabric/index.min.js'),
    'dart_startup.O4.js': size('benchmark/build/dart_startup.O4.js'),
    'dart_startup.O2.js': size('benchmark/build/dart_startup.O2.js'),
    'dart_bench.O4.js': size('benchmark/build/dart_bench.O4.js'),
    'dart_bench.O2.js': size('benchmark/build/dart_bench.O2.js'),
    'js_bench.js (scenarios only)': size('benchmark/web/js_bench.js'),
  };
}

// ------------------------------------------------------------------ server
Future<HttpServer> _startServer() {
  final files = createStaticHandler(root);
  Future<Response> handler(Request request) async {
    final r = await files(request);
    return r.change(headers: {'cache-control': 'no-store'});
  }

  return shelf_io.serve(handler, InternetAddress.loopbackIPv4, 0);
}

// ------------------------------------------------------------------ browser
Future<pp.Browser> _launch({bool headful = false}) => pp.puppeteer.launch(
      executablePath: chromePath,
      headless: !headful,
      defaultViewport:
          pp.DeviceViewport(width: 1280, height: 900, deviceScaleFactor: 1),
      args: const [
        '--js-flags=--expose-gc',
        '--disable-background-timer-throttling',
        '--disable-renderer-backgrounding',
        '--disable-backgrounding-occluded-windows',
        '--disable-extensions',
        '--no-first-run',
        '--hide-scrollbars',
        '--mute-audio',
        '--window-size=1300,1000',
      ],
    );

void _listen(pp.Page page, String tag) {
  page.onConsole.listen((m) {
    if ((m.type == pp.ConsoleMessageType.error ||
            m.type == pp.ConsoleMessageType.warning) &&
        !(m.text ?? '').contains('willReadFrequently')) {
      stdout.writeln('  [$tag console ${m.type.name}] ${m.text}');
    }
  });
  page.onError.listen((e) => stdout.writeln('  [$tag pageerror] $e'));
}

Future<Map<String, dynamic>> _waitResults(pp.Page page, String tag) async {
  String? lastProgress;
  final sw = Stopwatch()..start();
  while (true) {
    await Future<void>.delayed(const Duration(milliseconds: 500));
    final state = await page.evaluate<Map<dynamic, dynamic>>('''() => ({
      done: globalThis.__benchResults ?? null,
      error: globalThis.__benchError ?? null,
      progress: globalThis.__benchProgress ?? null,
    })''');
    if (state['error'] != null) {
      throw StateError('[$tag] page error: ${state['error']}');
    }
    if (state['done'] != null) {
      return jsonDecode(state['done'] as String) as Map<String, dynamic>;
    }
    final progress = state['progress'] as String?;
    if (progress != lastProgress && progress != null) {
      stdout.writeln(
          '  [$tag ${(sw.elapsedMilliseconds / 1000).toStringAsFixed(0)}s] $progress');
      lastProgress = progress;
    }
    if (sw.elapsed > const Duration(minutes: 40)) {
      throw TimeoutException('[$tag] benchmark did not finish');
    }
  }
}

Future<Map<String, dynamic>> _runBenchPage(String origin, String target,
    {required String scale,
    required String only,
    required bool headful,
    required bool withArtifacts,
    bool noGc = false}) async {
  final browser = await _launch(headful: headful);
  try {
    final page = await browser.newPage();
    _listen(page, target);
    final sep = _benchPages[target]!.contains('?') ? '&' : '?';
    final url = '$origin/${_benchPages[target]}${sep}scale=$scale'
        '${only.isEmpty ? '' : '&only=$only'}'
        '${withArtifacts ? '&samples=1&dumps=1' : ''}'
        '${noGc ? '&gc=0' : ''}';
    await page.goto(url,
        wait: pp.Until.load, timeout: const Duration(minutes: 2));
    final res = await _waitResults(page, target);
    if (withArtifacts) {
      res['samples'] = jsonDecode(
          await page.evaluate<String>('() => globalThis.__benchSamples'));
      res['dumps'] = jsonDecode(
          await page.evaluate<String>('() => globalThis.__benchDumps'));
    }
    return res;
  } finally {
    await browser.close();
  }
}

Future<Map<String, dynamic>> _runStartup(
    String origin, String target, int loads) async {
  stdout.writeln('\n[startup] $target x$loads');
  final browser = await _launch();
  final samples = <Map<String, dynamic>>[];
  try {
    for (var i = 0; i < loads; i++) {
      final context = await browser.createIncognitoBrowserContext();
      try {
        final page = await context.newPage();
        _listen(page, 'startup $target');
        await page.setCacheEnabled(false);
        await page.goto('$origin/${_startupPages[target]}',
            wait: pp.Until.load);
        await page.waitForFunction('() => globalThis.__startup !== undefined',
            timeout: const Duration(seconds: 30));
        final raw = jsonDecode(
                await page.evaluate<String>('() => globalThis.__startup'))
            as Map<String, dynamic>;
        double d(String k) => (raw[k] as num).toDouble();
        samples.add({
          ...raw,
          'fetchMs': d('responseEnd') - d('fetchStart'),
          'evalMs': d('libEvaluated') - d('responseEnd'),
          'firstCanvasMs': d('ready') - d('libEvaluated'),
          'totalMs': d('ready') - d('t0'),
        });
      } finally {
        await context.close();
      }
    }
  } finally {
    await browser.close();
  }
  // the first load warms the OS file cache / Chrome process: drop it
  final kept = samples.length > 3 ? samples.sublist(1) : samples;
  Map<String, dynamic> stat(String k) =>
      _stats([for (final s in kept) (s[k] as num).toDouble()]);
  return {
    'loads': samples.length,
    'kept': kept.length,
    'fetchMs': stat('fetchMs'),
    'evalMs': stat('evalMs'),
    'firstCanvasMs': stat('firstCanvasMs'),
    'totalMs': stat('totalMs'),
    'samples': samples,
  };
}

Future<Map<String, dynamic>> _environment(String origin) async {
  final browser = await _launch();
  try {
    final page = await browser.newPage();
    await page.goto('$origin/benchmark/web/js.html?only=__none__',
        wait: pp.Until.load);
    final gpu = await page.evaluate<String>('''() => {
      const gl = document.createElement('canvas').getContext('webgl');
      if (!gl) return 'no webgl';
      const ext = gl.getExtension('WEBGL_debug_renderer_info');
      return ext ? gl.getParameter(ext.UNMASKED_RENDERER_WEBGL) : 'unknown';
    }''');
    String cpu = 'unknown';
    try {
      final r = await Process.run('powershell',
          ['-NoProfile', '-Command', '(Get-CimInstance Win32_Processor).Name']);
      cpu = (r.stdout as String).trim();
    } catch (_) {}
    return {
      'date': DateTime.now().toIso8601String(),
      'os': Platform.operatingSystemVersion,
      'cpu': cpu,
      'logicalProcessors': Platform.numberOfProcessors,
      'chrome': await browser.version,
      'userAgent': await browser.userAgent,
      'webglRenderer': gpu,
      'dartSdk': Platform.version,
    };
  } finally {
    await browser.close();
  }
}

// ------------------------------------------------------------------ profile
Future<void> _profile(String origin, String id, String scale) async {
  for (final target in ['dart', 'js']) {
    final browser = await _launch();
    try {
      final page = await browser.newPage();
      _listen(page, target);
      final path = target == 'dart'
          ? 'benchmark/web/dart.html?build=prof'
          : 'benchmark/web/js.html?x=1';
      await page.goto('$origin/$path&only=$id&scale=$scale&wait=1',
          wait: pp.Until.load);
      final profiler = page.devTools.profiler;
      await profiler.enable();
      await profiler.setSamplingInterval(100);
      await profiler.start();
      await page.evaluate<Object?>('() => { globalThis.__benchGo = true; }');
      await _waitResults(page, target);
      final prof = await profiler.stop();
      String keyOf(ProfileNode node) {
        final cf = node.callFrame;
        final file = cf.url.split('/').last;
        final name = cf.functionName.isEmpty ? '(anonymous)' : cf.functionName;
        return '$name  [$file:${cf.lineNumber + 1}]';
      }

      final parent = <int, ProfileNode>{};
      for (final node in prof.nodes) {
        for (final c in node.children ?? const <int>[]) {
          parent[c] = node;
        }
      }
      final hits = <String, int>{};
      // hot function → caller chain (2 levels) → samples
      final callers = <String, Map<String, int>>{};
      var total = 0;
      for (final node in prof.nodes) {
        final h = node.hitCount ?? 0;
        if (h == 0) continue;
        final key = keyOf(node);
        hits[key] = (hits[key] ?? 0) + h;
        total += h;
        final p1 = parent[node.id], p2 = p1 == null ? null : parent[p1.id];
        final ck = '${p1 == null ? '-' : keyOf(p1)} <- '
            '${p2 == null ? '-' : keyOf(p2)}';
        final m = callers.putIfAbsent(key, () => {});
        m[ck] = (m[ck] ?? 0) + h;
      }
      final sorted = hits.entries.toList()
        ..sort((a, b) => b.value.compareTo(a.value));
      stdout.writeln('\n=== CPU profile $target, scenario $id (self time, '
          '$total samples @100us) ===');
      for (final e in sorted.take(30)) {
        stdout.writeln(
            '${(e.value * 100 / total).toStringAsFixed(1).padLeft(5)}%  ${e.key}');
      }
      stdout.writeln('--- top callers of the 6 hottest functions ---');
      for (final e in sorted.where((e) => !e.key.startsWith('(')).take(6)) {
        stdout.writeln(e.key);
        final cs = callers[e.key]!.entries.toList()
          ..sort((a, b) => b.value.compareTo(a.value));
        for (final c in cs.take(4)) {
          stdout.writeln(
              '    ${(c.value * 100 / total).toStringAsFixed(1).padLeft(5)}%'
              '  ${c.key}');
        }
      }
    } finally {
      await browser.close();
    }
  }
}

// ------------------------------------------------------------------ stats
double _percentile(List<double> sorted, double p) {
  if (sorted.isEmpty) return double.nan;
  final pos = (sorted.length - 1) * p;
  final lo = pos.floor(), hi = pos.ceil();
  return sorted[lo] + (sorted[hi] - sorted[lo]) * (pos - lo);
}

Map<String, dynamic> _stats(List<double> samples) {
  final s = [...samples]..sort();
  final mean = s.isEmpty ? double.nan : s.reduce((a, b) => a + b) / s.length;
  return {
    'n': s.length,
    'median': _percentile(s, 0.5),
    'p10': _percentile(s, 0.1),
    'p90': _percentile(s, 0.9),
    'mean': mean,
    'min': s.isEmpty ? double.nan : s.first,
    'max': s.isEmpty ? double.nan : s.last,
  };
}

// ------------------------------------------------------------------ report
class _Report {
  _Report(this.markdown, this.summary, this.equivalence);
  final String markdown;
  final Map<String, dynamic> summary;
  final Map<String, dynamic> equivalence;
}

String _f(num? v, [int d = 2]) =>
    v == null || v.isNaN ? '-' : v.toStringAsFixed(d);

_Report _buildReport(
  Map<String, dynamic> env,
  Map<String, dynamic> sizes,
  List<Map<String, dynamic>> runs,
  Map<String, dynamic>? startup,
  List<String> targets,
) {
  final headless = runs.where((r) => r['headful'] != true).toList();
  // scenario id → target → list of per-run stats
  final perRun = <String, Map<String, List<Map<String, dynamic>>>>{};
  final names = <String, String>{};
  final ops = <String, int>{};
  final order = <String>[];
  for (final run in headless) {
    for (final t in targets) {
      final res = (run['results'] as Map)[t] as Map<String, dynamic>?;
      if (res == null) continue;
      for (final sc
          in (res['scenarios'] as List).cast<Map<String, dynamic>>()) {
        final id = sc['id'] as String;
        if (!names.containsKey(id)) order.add(id);
        names[id] = sc['name'] as String;
        ops[id] = sc['ops'] as int;
        final st = _stats(
            (sc['samples'] as List).map((e) => (e as num).toDouble()).toList());
        sc['stats'] = st;
        perRun.putIfAbsent(id, () => {}).putIfAbsent(t, () => []).add(st);
      }
    }
  }

  // equivalence: check strings dart vs js, per run
  final equivalence = <String, dynamic>{};
  for (final id in order) {
    final rows = <String, dynamic>{};
    for (final run in runs) {
      final checks = <String, Object?>{};
      for (final t in targets) {
        final res = (run['results'] as Map)[t] as Map<String, dynamic>?;
        final sc = (res?['scenarios'] as List?)
            ?.cast<Map<String, dynamic>>()
            .where((s) => s['id'] == id)
            .firstOrNull;
        checks[t] = sc?['check'];
      }
      rows['run${run['run']}'] = checks;
    }
    final all =
        rows.values.expand((m) => (m as Map).values).map((v) => '$v').toSet();
    equivalence[id] = {'equal': all.length == 1, 'checks': rows};
  }
  // pixel comparisons of the first run
  final pixel = _comparePixels(runs.first, targets);
  equivalence['__pixels'] = pixel;

  final summary = <String, dynamic>{};
  final b = StringBuffer();
  b.writeln('# fabric_dart vs fabric.js — benchmark ${env['date']}');
  b.writeln();
  b.writeln('- CPU: ${env['cpu']} (${env['logicalProcessors']} threads)');
  b.writeln('- OS: ${env['os']}');
  b.writeln(
      '- Chrome: ${env['chrome']} (headless; WebGL renderer: ${env['webglRenderer']})');
  b.writeln('- Dart SDK: ${env['dartSdk']}');
  b.writeln('- Runs: ${headless.length} headless'
      '${runs.length > headless.length ? ' + ${runs.length - headless.length} headful' : ''}; '
      'per-run statistic = median of the iterations; table = median of the run medians.');
  b.writeln();
  b.writeln('## Scenarios (ms per iteration, lower is better)');
  b.writeln();
  b.writeln(
      '| scenario | Dart -O4 ms | JS ms | Dart/JS | Dart -O2 ms | O2/JS | '
      'p10–p90 Dart -O4 | p10–p90 JS | run spread O4 / JS | ops/s O4 / JS | equal |');
  b.writeln('|---|---:|---:|---:|---:|---:|---|---|---|---|:-:|');
  for (final id in order) {
    double med(String t) {
      final l = perRun[id]?[t];
      if (l == null || l.isEmpty) return double.nan;
      final ms = l.map((s) => s['median'] as double).toList()..sort();
      return _percentile(ms, 0.5);
    }

    String spread(String t) {
      final l = perRun[id]?[t];
      if (l == null || l.length < 2) return '-';
      final ms = l.map((s) => s['median'] as double).toList();
      final mx = ms.reduce(math.max), mn = ms.reduce(math.min);
      return '${_f((mx - mn) / med(t) * 100, 0)}%';
    }

    String range(String t) {
      final l = perRun[id]?[t];
      if (l == null || l.isEmpty) return '-';
      final p10 = [for (final s in l) s['p10'] as double]..sort();
      final p90 = [for (final s in l) s['p90'] as double]..sort();
      return '${_f(_percentile(p10, 0.5))}–${_f(_percentile(p90, 0.5))}';
    }

    final o4 = med('dartO4'), o2 = med('dartO2'), js = med('js');
    double opsPerSec(double ms) => ops[id]! / (ms / 1000);
    summary[id] = {
      'name': names[id],
      'dartO4': o4,
      'dartO2': o2,
      'js': js,
      'ratioO4': o4 / js,
      'ratioO2': o2 / js,
      'opsPerSecO4': opsPerSec(o4),
      'opsPerSecJs': opsPerSec(js),
    };
    final eq = (equivalence[id] as Map)['equal'] == true ? 'yes' : '**NO**';
    b.writeln('| `$id` ${names[id]} | ${_f(o4)} | ${_f(js)} | '
        '**${_f(o4 / js)}×** | ${_f(o2)} | ${_f(o2 / js)}× | '
        '${range('dartO4')} | ${range('js')} | ${spread('dartO4')} / ${spread('js')} | '
        '${_f(opsPerSec(o4), 0)} / ${_f(opsPerSec(js), 0)} | $eq |');
  }

  final headful = runs.where((r) => r['headful'] == true).toList();
  if (headful.isNotEmpty) {
    b.writeln();
    b.writeln('## Headful run (1 run, median ms)');
    b.writeln();
    b.writeln('| scenario | Dart -O4 | JS | Dart/JS | Dart -O2 |');
    b.writeln('|---|---:|---:|---:|---:|');
    for (final id in order) {
      double med(String t) {
        final res =
            (headful.first['results'] as Map)[t] as Map<String, dynamic>?;
        final sc = (res?['scenarios'] as List?)
            ?.cast<Map<String, dynamic>>()
            .where((s) => s['id'] == id)
            .firstOrNull;
        if (sc == null) return double.nan;
        return _stats((sc['samples'] as List)
            .map((e) => (e as num).toDouble())
            .toList())['median'] as double;
      }

      b.writeln('| `$id` | ${_f(med('dartO4'))} | ${_f(med('js'))} | '
          '${_f(med('dartO4') / med('js'))}× | ${_f(med('dartO2'))} |');
    }
  }

  if (startup != null) {
    b.writeln();
    b.writeln('## Startup (cold page load, no HTTP cache; median of '
        '${(startup.values.first as Map)['kept']} loads, ms)');
    b.writeln();
    b.writeln(
        '| target | fetch | parse+eval bundle | first canvas ready (after eval) | total (script tag → canvas) |');
    b.writeln('|---|---:|---:|---:|---:|');
    for (final t in targets) {
      final s = startup[t] as Map?;
      if (s == null) continue;
      String m(String k) => _f((s[k] as Map)['median'] as double);
      b.writeln(
          '| $t | ${m('fetchMs')} | ${m('evalMs')} | ${m('firstCanvasMs')} | ${m('totalMs')} |');
    }
  }

  b.writeln();
  b.writeln('## Bundle sizes (bytes)');
  b.writeln();
  b.writeln('| file | raw | gzip -9 |');
  b.writeln('|---|---:|---:|');
  sizes.forEach((k, v) => b.writeln('| $k | ${v['raw']} | ${v['gzip']} |'));

  b.writeln();
  b.writeln('## Equivalence');
  b.writeln();
  b.writeln(
      'Check values (count/hash) must be identical on every target and run.');
  b.writeln();
  for (final id in order) {
    final e = equivalence[id] as Map;
    if (e['equal'] == true) {
      final first = ((e['checks'] as Map).values.first as Map).values.first;
      b.writeln('- `$id`: equal (`$first`)');
    } else {
      b.writeln('- `$id`: **DIFFERENT** `${jsonEncode(e['checks'])}`');
    }
  }
  b.writeln();
  b.writeln('Pixel comparison of the sample renders (pixelmatch threshold 0.1, '
      'anti-aliasing excluded), Dart vs JS, run 1:');
  b.writeln();
  pixel.forEach((k, v) => b.writeln('- `$k`: $v'));
  return _Report(b.toString(), summary, equivalence);
}

Map<String, String> _comparePixels(
    Map<String, dynamic> run, List<String> targets) {
  final out = <String, String>{};
  final results = run['results'] as Map;
  final js = (results['js'] as Map?)?['samples'] as Map?;
  if (js == null) return out;
  for (final t in targets.where((t) => t != 'js')) {
    final dart = (results[t] as Map?)?['samples'] as Map?;
    if (dart == null) continue;
    for (final key in js.keys) {
      final a = dart[key] as String?, b = js[key] as String?;
      if (a == null || b == null) {
        out['$t/$key'] = 'missing sample';
        continue;
      }
      final ia = _decodeDataUrl(a), ib = _decodeDataUrl(b);
      if (ia.width != ib.width || ia.height != ib.height) {
        out['$t/$key'] =
            'size differs ${ia.width}x${ia.height} vs ${ib.width}x${ib.height}';
        continue;
      }
      final exact = _bytesEqual(ia.data, ib.data);
      final diff =
          pixelmatch(ia.data, ib.data, ia.width, ia.height, threshold: 0.1);
      out['$t/$key'] = exact
          ? 'identical bytes'
          : '$diff px differ (${_f(diff * 100 / (ia.width * ia.height), 3)}%)';
    }
  }
  return out;
}

bool _bytesEqual(Uint8List a, Uint8List b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

class _Rgba {
  _Rgba(this.width, this.height, this.data);
  final int width, height;
  final Uint8List data;
}

_Rgba _decodeDataUrl(String url) {
  final bytes = base64Decode(url.substring(url.indexOf(',') + 1));
  final decoded = img.decodePng(bytes)!;
  final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
  return _Rgba(rgba.width, rgba.height,
      Uint8List.fromList(rgba.getBytes(order: img.ChannelOrder.rgba)));
}

void _writeArtifacts(Map<String, dynamic> run, String dir, _Report report) {
  final d = Directory(dir)..createSync(recursive: true);
  final results = run['results'] as Map;
  results.forEach((t, res) {
    final samples = (res as Map)['samples'] as Map? ?? {};
    samples.forEach((k, v) {
      final url = v as String;
      File('${d.path}/$t.$k.png')
          .writeAsBytesSync(base64Decode(url.substring(url.indexOf(',') + 1)));
    });
    final dumps = res['dumps'] as Map? ?? {};
    dumps.forEach((k, v) {
      File('${d.path}/$t.$k.txt').writeAsStringSync(v as String);
    });
  });
  // first difference of every dump that is not identical between dart and js
  final js = (results['js'] as Map?)?['dumps'] as Map? ?? {};
  final notes = StringBuffer();
  for (final t in results.keys.where((t) => t != 'js')) {
    final dart = (results[t] as Map)['dumps'] as Map? ?? {};
    for (final k in js.keys) {
      final a = dart[k] as String?, b = js[k] as String?;
      if (a == null || b == null || a == b) continue;
      var i = 0;
      while (i < a.length && i < b.length && a[i] == b[i]) {
        i++;
      }
      String ctx(String s) =>
          s.substring(math.max(0, i - 120), math.min(s.length, i + 120));
      notes.writeln(
          '== $t/$k: first difference at $i (len ${a.length} vs ${b.length})');
      notes.writeln('dart: ${ctx(a)}');
      notes.writeln('js  : ${ctx(b)}');
    }
  }
  if (notes.isNotEmpty) {
    File('${d.path}/dump_differences.txt').writeAsStringSync(notes.toString());
  }
}

// ------------------------------------------------------------------ misc
/// JSON cannot hold NaN/Infinity (missing targets): replaced by null.
Object? _clean(Object? v) {
  if (v is double && !v.isFinite) return null;
  if (v is Map) return {for (final e in v.entries) '${e.key}': _clean(e.value)};
  if (v is List) return [for (final e in v) _clean(e)];
  return v;
}

String _packageRoot() {
  var dir = File(Platform.script.toFilePath()).parent.parent;
  if (!File('${dir.path}/pubspec.yaml').existsSync()) dir = Directory.current;
  return dir.absolute.path;
}

String _stamp() {
  final n = DateTime.now();
  String two(int v) => v.toString().padLeft(2, '0');
  return '${n.year}-${two(n.month)}-${two(n.day)}_${two(n.hour)}${two(n.minute)}${two(n.second)}';
}

class _Args {
  _Args(List<String> argv) {
    for (var i = 0; i < argv.length; i++) {
      final a = argv[i];
      if (!a.startsWith('--')) continue;
      final eq = a.indexOf('=');
      if (eq > 0) {
        _values[a.substring(2, eq)] = a.substring(eq + 1);
      } else if (i + 1 < argv.length && !argv[i + 1].startsWith('--')) {
        _values[a.substring(2)] = argv[++i];
      } else {
        _flags.add(a.substring(2));
      }
    }
  }

  final _values = <String, String>{};
  final _flags = <String>{};
  String? value(String k) => _values[k];
  bool flag(String k) => _flags.contains(k);
}
