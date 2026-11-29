// Port of fabric.js `packages/e2e/tests/types.ts` (`renderTestType`) and of
// the browser half of `tests/visual-output/rendering/index.ts` +
// `index.spec.ts`.
//
// The "node" step of the upstream spec (node-canvas) has no Dart equivalent
// and is not run; cases with `disabled: 'browser'` are therefore skipped.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/fabric_dart.dart' as fabric;
import 'package:fabric_dart/src/config.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../../support/golden.dart';

/// Directory of this spec, relative to the package root.
const String renderingDir = 'test/e2e/visual_output/rendering';

/// TS `renderTestType`. The `fabric` namespace parameter of
/// `renderFunction` is dropped (Dart code imports the classes directly).
class RenderTestType {
  RenderTestType({
    required this.size,
    required this.percentage,
    required this.title,
    required this.golden,
    required this.renderFunction,
    this.snapshotSuffix,
    this.enableGLFiltering,
    this.only = false,
    this.disabled,
  });

  final List<int> size;
  final double percentage;
  final String title;
  String? snapshotSuffix;
  final bool? enableGLFiltering;
  final String golden;
  final bool only;

  /// `'node'`, `'browser'`, `true` or `null`.
  final Object? disabled;

  /// Returns a dataURL to compare instead of the canvas screenshot.
  final Future<String?> Function(Canvas canvas) renderFunction;
}

/// Playwright's `sanitizeFilePathBeforeExtension`, applied by
/// `toMatchSnapshot({name})` when `name` is a string (not when it is the
/// `[snapshotSuffix, golden]` array): e.g. `clipping01_SVG.png` is stored as
/// `clipping01-SVG.png`.
String sanitizeSnapshotName(String name) {
  final dot = name.lastIndexOf('.');
  final ext = dot > 0 ? name.substring(dot) : '';
  final base = name.substring(0, name.length - ext.length);
  return base.replaceAll(
          RegExp(r'[\x00-\x2C\x2E-\x2F\x3A-\x40\x5B-\x60\x7B-\x7F]+'), '-') +
      ext;
}

/// Static `ownDefaults` maps a render case may mutate (e.g.
/// `FabricObject.ownDefaults.objectCaching = false`). Upstream every case
/// runs in a fresh page, so they are restored after each case.
List<Map<String, dynamic>> _ownDefaultsMaps() => [
      fabric.BaseFabricObject.ownDefaults,
      fabric.FabricObject.ownDefaults,
      fabric.ActiveSelection.ownDefaults,
      fabric.Circle.ownDefaults,
      fabric.Ellipse.ownDefaults,
      fabric.Group.ownDefaults,
      fabric.FabricImage.ownDefaults,
      fabric.Polyline.ownDefaults,
      fabric.Polygon.ownDefaults,
      fabric.Rect.ownDefaults,
      fabric.Triangle.ownDefaults,
      fabric.FabricText.ownDefaults,
      fabric.IText.ownDefaults,
      fabric.Textbox.ownDefaults,
    ];

/// Registers one `test` per case, like the upstream `index.spec.ts`.
///
/// Each case gets a fresh `#canvas` (800x600, `enableRetinaScaling: false`):
/// upstream every Playwright `test` opens a new page (`setupApp` does
/// `page.goto`), so `beforeRenderTest` builds a new canvas per case and no
/// state (e.g. a `viewportTransform` translation, which `setZoom(1)` keeps,
/// or `preserveObjectStacking`) leaks from one case to the next.
void runRenderTests(List<RenderTestType> renderTests) {
  late Canvas canvas;
  late web.HTMLCanvasElement el;

  late List<Map<String, dynamic>> savedDefaults;

  setUp(() {
    savedDefaults = [for (final m in _ownDefaultsMaps()) Map.of(m)];
    el = web.document.createElement('canvas') as web.HTMLCanvasElement
      ..id = 'canvas'
      ..width = 800
      ..height = 600;
    web.document.body!.append(el);
    canvas = Canvas(el, {'enableRetinaScaling': false});
  });

  tearDown(() async {
    await canvas.dispose();
    el.remove();
    // every upstream Playwright test gets a fresh page, i.e. a fresh config
    config.restoreDefaults();
    final maps = _ownDefaultsMaps();
    for (var i = 0; i < maps.length; i++) {
      maps[i]
        ..clear()
        ..addAll(savedDefaults[i]);
    }
  });

  final focused = renderTests.where((t) => t.only).toList();
  final casesToRun = focused.isNotEmpty ? focused : renderTests;

  for (final testCase in casesToRun) {
    if (testCase.disabled == true) continue;
    final goldenName = testCase.golden;
    final snapshotName = testCase.snapshotSuffix != null
        ? '${testCase.snapshotSuffix}/$goldenName'
        : sanitizeSnapshotName(goldenName);

    test(testCase.title, () async {
      if (testCase.enableGLFiltering != null) {
        config.configure({'enableGLFiltering': testCase.enableGLFiltering});
      }
      canvas.clear();
      canvas.setZoom(1);
      canvas.backgroundColor = 'white';
      canvas.setDimensions(
          {'width': testCase.size[0], 'height': testCase.size[1]});
      final output = await testCase.renderFunction(canvas);
      final RgbaImage actual;
      if (output != null && output.isNotEmpty) {
        actual = decodeDataUrl(output);
      } else {
        // pending requestRenderAll (rAF) runs before Playwright's screenshot
        await nextAnimationFrames();
        actual = screenshotCanvas(canvas);
      }
      await expectMatchesGolden(actual, renderingDir, snapshotName,
          maxDiffPixelRatio: testCase.percentage);
    },
        skip: testCase.disabled == 'browser'
            ? 'node-only upstream (disabled: browser)'
            : false);
  }
}
