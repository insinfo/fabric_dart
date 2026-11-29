// VM side of the e2e interaction harness: compiles the browser app
// (test/e2e/app/main.dart) once with `dart compile js` into
// `.dart_tool/e2e/main.dart.js`.
//
// Cache: the compilation is skipped when the output is newer than every file
// listed in `main.dart.js.deps` (written by dart2js: all libraries the app
// depends on, i.e. lib/, test/e2e/**/app.dart, packages) and than
// `.dart_tool/package_config.json`. Set `E2E_FORCE_BUILD=1` to force it.
// A file lock serializes concurrent test files (each runs in its own isolate).
@TestOn('vm')
library;

import 'dart:io';

import 'package:test/test.dart';

/// Root of the `fabric_dart` package (directory holding `pubspec.yaml`).
String packageRoot() {
  var dir = Directory.current.absolute;
  while (true) {
    final pubspec = File('${dir.path}/pubspec.yaml');
    if (pubspec.existsSync() &&
        pubspec.readAsStringSync().contains('name: fabric_dart')) {
      return dir.path;
    }
    final parent = dir.parent;
    if (parent.path == dir.path) {
      throw StateError('Cannot find the fabric_dart package root');
    }
    dir = parent;
  }
}

/// `.dart_tool/e2e` (compiled app, failure artifacts).
String e2eOutDir() => '${packageRoot()}/.dart_tool/e2e';

Future<void>? _compiling;

/// Compiles the browser app if needed (memoized per isolate).
Future<void> ensureAppCompiled() => _compiling ??= _ensureAppCompiled();

Future<void> _ensureAppCompiled() async {
  final root = packageRoot();
  final outDir = Directory(e2eOutDir())..createSync(recursive: true);
  final js = File('${outDir.path}/main.dart.js');
  final lock =
      await File('${outDir.path}/build.lock').open(mode: FileMode.append);
  await lock.lock(FileLock.blockingExclusive);
  try {
    if (Platform.environment['E2E_FORCE_BUILD'] != '1' &&
        _isUpToDate(root, js)) {
      return;
    }
    final watch = Stopwatch()..start();
    stdout.writeln('[e2e] compiling test/e2e/app/main.dart with dart2js...');
    final result = await Process.run(
      Platform.resolvedExecutable,
      [
        'compile',
        'js',
        'test/e2e/app/main.dart',
        '-o',
        '${outDir.path}/main.tmp.js',
      ],
      workingDirectory: root,
    );
    if (result.exitCode != 0) {
      throw StateError('dart compile js failed (${result.exitCode}):\n'
          '${result.stdout}\n${result.stderr}');
    }
    // compiled to a temporary name, so a page loading the previous build
    // (another `dart test` process) never reads a half written file
    for (final ext in ['', '.map', '.deps']) {
      final tmp = File('${outDir.path}/main.tmp.js$ext');
      if (tmp.existsSync()) tmp.renameSync('${js.path}$ext');
    }
    stdout.writeln('[e2e] compiled in ${watch.elapsed.inSeconds}s');
  } finally {
    await lock.unlock();
    await lock.close();
  }
}

bool _isUpToDate(String root, File js) {
  final deps = File('${js.path}.deps');
  if (!js.existsSync() || !deps.existsSync()) return false;
  final built = js.lastModifiedSync();
  final inputs = <String>[
    '$root/.dart_tool/package_config.json',
    for (final line in deps.readAsLinesSync())
      if (line.trim().startsWith('file:')) Uri.parse(line.trim()).toFilePath(),
  ];
  for (final path in inputs) {
    final file = File(path);
    if (!file.existsSync() || file.lastModifiedSync().isAfter(built)) {
      return false;
    }
  }
  return true;
}
