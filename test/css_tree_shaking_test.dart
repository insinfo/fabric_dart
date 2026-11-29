// Proves that the opt-in CSS of the vanilla_context_menu / ruler ports is
// tree-shaken: an app that uses the libraries without importing
// `*_css.dart` does not ship the stylesheet in its compiled JS.
//
//   dart test -p vm test/css_tree_shaking_test.dart
@TestOn('vm')
@Timeout(Duration(minutes: 8))
library;

import 'dart:io';

import 'package:test/test.dart';

const _usesLibs = '''
  final scope = web.document.body!;
  final menu = VanillaContextMenu(ConfigurableOptions(scope: scope, menuItems: [
    MenuOption(label: 'a', iconHTML: '<b>x</b>', callback: (_) {}),
    MenuItem.hr,
    MenuOption(label: 'b', nestedMenu: [MenuOption(label: 'c')]),
  ]));
  final ruler = Ruler(RulerOptions(container: scope));
  ruler.api.setSpace(1.5);
  ruler.api.setGuides(ruler.api.getGuides());
  menu.off();
''';

const _plainMain = '''
import 'package:fabric_dart/ruler.dart';
import 'package:fabric_dart/vanilla_context_menu.dart';
import 'package:web/web.dart' as web;

void main() {
$_usesLibs}
''';

const _cssMain = '''
import 'package:fabric_dart/ruler.dart';
import 'package:fabric_dart/ruler_css.dart';
import 'package:fabric_dart/vanilla_context_menu.dart';
import 'package:fabric_dart/vanilla_context_menu_css.dart';
import 'package:web/web.dart' as web;

void main() {
  injectVanillaContextMenuCss();
  injectRulerCss();
$_usesLibs}
''';

/// Characteristic fragments that only exist in the CSS strings.
const _vanillaCssSnippet = 'transition-timing-function: ease-in-out';
const _rulerCssSnippet = 'rgba(206, 219, 236, .5)';

Future<String> _compile(Directory dir, String name, String source) async {
  final main = File('${dir.path}/$name.dart')..writeAsStringSync(source);
  final out = '${dir.path}/$name.js';
  final packages =
      File('${Directory.current.path}/.dart_tool/package_config.json');
  final result = await Process.run(Platform.resolvedExecutable, [
    'compile',
    'js',
    '-O2',
    '--packages=${packages.path}',
    '-o',
    out,
    main.path,
  ]);
  expect(result.exitCode, 0,
      reason: 'dart compile js failed:\n${result.stdout}\n${result.stderr}');
  return File(out).readAsStringSync();
}

void main() {
  late Directory tmp;

  setUpAll(() {
    tmp = Directory.systemTemp.createTempSync('fabric_dart_css_tree_shaking');
  });

  tearDownAll(() {
    tmp.deleteSync(recursive: true);
  });

  test('the CSS is only in the JS of apps that import *_css.dart', () async {
    final plain = await _compile(tmp, 'plain_main', _plainMain);
    final withCss = await _compile(tmp, 'css_main', _cssMain);

    // sanity: the libraries are compiled in
    expect(plain, contains('PJsSKU2kCXjeIsVSdFoI'));
    expect(plain, contains('rul_wrapper'));

    expect(plain, isNot(contains(_vanillaCssSnippet)));
    expect(plain, isNot(contains(_rulerCssSnippet)));
    expect(withCss, contains(_vanillaCssSnippet));
    expect(withCss, contains(_rulerCssSnippet));

    // ignore: avoid_print
    print('dart compile js -O2: without *_css.dart ${plain.length} bytes, '
        'with *_css.dart ${withCss.length} bytes '
        '(+${withCss.length - plain.length})');
  });
}
