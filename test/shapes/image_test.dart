// Port of fabric.js `src/shapes/Image.spec.ts`.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/filters/base_filter.dart';
import 'package:fabric_dart/src/filters/brightness.dart';
import 'package:fabric_dart/src/filters/canvas2d_filter_backend.dart';
import 'package:fabric_dart/src/filters/contrast.dart';
import 'package:fabric_dart/src/filters/filter_backend.dart';
import 'package:fabric_dart/src/filters/resize.dart';
import 'package:fabric_dart/src/filters/typedefs.dart';
import 'package:fabric_dart/src/filters/web_gl_filter_backend.dart';
import 'package:fabric_dart/src/parser/load_svg_from_string.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/internals/console.dart';
import 'package:fabric_dart/src/util/transform_matrix_removal.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import '../support/utils.dart';

/// TS imports `test/fixtures/test_image.gif` as an asset URL; `dart test`
/// serves `test/` so the fixture is reachable relative to this test.
final String IMG_SRC =
    Uri.base.resolve('../fixtures/test_image.gif').toString();

/// TS `new URL(IMG_SRC, import.meta.url).pathname` (only the basename matters
/// since `toEqualSVG` normalizes `xlink:href` links).
final String imgSrcUrl = Uri.parse(IMG_SRC).path;

const double IMG_WIDTH = 276;
const double IMG_HEIGHT = 110;
const String IMG_URL_NON_EXISTING = 'http://www.google.com/non-existing';

final Map<String, dynamic> REFERENCE_IMG_OBJECT =
    createReferenceObject('Image', {
  'width': IMG_WIDTH,
  'height': IMG_HEIGHT,
  'strokeWidth': 0,
  'src': IMG_SRC,
  'filters': [],
  'crossOrigin': null,
  'cropX': 0,
  'cropY': 0,
});

/// Snapshot `FabricImage > Svg export > It exports an svg with styles for an
/// image with stroke 1` (already passed through `sanitizeSVG`).
const String _svgExportSnapshot =
    '<g transform="matrix(1 0 0 1 83.5 83.5)"  >\n'
    '<filter id="SVGID" y="-45.33%" height="190.66%" x="-36%" width="172%" >\n'
    '\t<feGaussianBlur in="SourceAlpha" stdDeviation="12"></feGaussianBlur>\n'
    '\t<feOffset dx="0" dy="14" result="oBlur" ></feOffset>\n'
    '\t<feFlood flood-color="rgb(0,0,0)" flood-opacity="0.5"/>\n'
    '\t<feComposite in2="oBlur" operator="in" />\n'
    '\t<feMerge>\n'
    '\t\t<feMergeNode></feMergeNode>\n'
    '\t\t<feMergeNode in="SourceGraphic"></feMergeNode>\n'
    '\t</feMerge>\n'
    '</filter>\n'
    '<clipPath id="SVGID">\n'
    '\t<rect x="-75" y="-75" width="150" height="150" />\n'
    '</clipPath>\n'
    '\t<image style="stroke: rgb(255,0,0); stroke-width: 11; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;filter: url(#SVGID);"  xlink:href="assets/xlink:href=" x="-85" y="-85" width="200" height="200" clip-path="url(#SVGID)" ></image>\n'
    '\t<rect x="-75" y="-75" width="150" height="150" style="stroke: rgb(255,0,0); stroke-width: 11; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: none; fill-rule: nonzero; opacity: 1;filter: url(#SVGID);" />\n'
    '</g>\n';

const String IMAGE_DATA_URL =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAA4AAAARCAYAAADtyJ2fAAAACXBIWXMAAAsSAAALEgHS3X78AAAAGXRFWHRTb2Z0d2FyZQBBZG9iZSBJbWFnZVJlYWR5ccllPAAAAVBJREFUeNqMU7tOBDEMtENuy614/QE/gZBOuvJK+Et6CiQ6JP6ExxWI7bhL1vgVExYKLPmsTTIzjieHd+MZZSBIAJwEyJU0EWaum+lNljRux3O6nl70Gx/GUwUeyYcDJWZNhMK1aEXYe95Mz4iP44kDTRUZSWSq1YEHri0/HZxXfGSFBN+qDEJTrNI+QXRBviZ7eWCQgjsg+IHiHYB30MhqUxwcmH1Arc2kFDwkBldeFGJLPqs/AbbF2dWgUym6Z2Tb6RVzYxG1wUnmaNcOonZiU0++l6C7FzoQY42g3+8jz+GZ+dWMr1rRH0OjAFhPO+VJFx/vWDqPmk8H97CGBUYUiqAGW0PVe1+aX8j2Ll0tgHtvLx6AK9Tu1ZTFTQ0ojChqGD4qkOzeAuzVfgzsaTym1ClS+IdwtQCFooQMBTumNun1H6Bfcc9/MUn4R3wJMAAZH6MmA4ht4gAAAABJRU5ErkJggg==';

/// TS `new Image(width?, height?)`.
web.HTMLImageElement _newImage([int? width, int? height]) {
  final img = web.HTMLImageElement();
  if (width != null) img.width = width;
  if (height != null) img.height = height;
  return img;
}

web.HTMLImageElement newImg([String? src]) {
  final img = web.document.createElement('img') as web.HTMLImageElement;
  img.src = src ?? IMG_SRC;
  return img;
}

typedef _ImageFactory = FabricImage Function(
    web.HTMLImageElement el, Map<String, dynamic> options);

Future<FabricImage> createImage({
  double? w,
  double? h,
  String? src,
  Map<String, dynamic> extra = const {},
  _ImageFactory? create,
}) async {
  final source = src ?? IMG_SRC;
  final el = newImg(source);
  if (!el.complete) {
    final completer = Completer<void>();
    el.onload = ((web.Event _) => completer.complete()).toJS;
    el.onerror = ((web.Event _) => completer
        .completeError(FabricError('failed to load test image: $source'))).toJS;
    await completer.future;
  }
  final options = <String, dynamic>{
    'top': h != null ? h / 2 : IMG_HEIGHT / 2,
    'left': w != null ? w / 2 : IMG_WIDTH / 2,
    'width': w ?? IMG_WIDTH,
    'height': h ?? IMG_HEIGHT,
    ...extra,
  };
  return create != null ? create(el, options) : FabricImage(el, options);
}

web.Element makeImageElement(Map<String, String> attrs) {
  final el = web.document.createElement('image');
  attrs.forEach((k, v) => el.setAttribute(k, v));
  return el;
}

String basename(String path) => path.substring([
      path.lastIndexOf('\\'),
      path.lastIndexOf('/')
    ].reduce((a, b) => a > b ? a : b) +
    1);

/// JS `parseFloat(n.toFixed(d))`.
double _toFixed(double n, int d) => double.parse(n.toStringAsFixed(d));

/// TS `expect.poll(fn, { timeout })`.
Future<void> _poll(Object? Function() fn, Object? expected,
    {Duration timeout = const Duration(seconds: 2)}) async {
  final end = DateTime.now().add(timeout);
  while (true) {
    final value = fn();
    if (value == expected || DateTime.now().isAfter(end)) {
      expect(value, expected);
      return;
    }
    await Future<void>.delayed(const Duration(milliseconds: 20));
  }
}

/// TS `vi.spyOn(backend, 'applyFilters').mockImplementation(vi.fn())`.
class _SpyFilterBackend extends Canvas2dFilterBackend {
  final List<List<Object?>> calls = [];

  @override
  T2DPipelineState? applyFilters(
    List<BaseFilter> filters,
    web.CanvasImageSource sourceElement,
    num sourceWidth,
    num sourceHeight,
    web.HTMLCanvasElement targetCanvas, [
    String? cacheKey,
  ]) {
    calls.add([
      filters,
      sourceElement,
      sourceWidth,
      sourceHeight,
      targetCanvas,
      cacheKey
    ]);
    return null;
  }
}

/// TS `image.removeTexture = (key) => keys.push(key)` (instance override).
class _RemoveTextureSpyImage extends FabricImage {
  _RemoveTextureSpyImage(super.element, [super.options]);

  void Function(String key)? onRemoveTexture;

  @override
  void removeTexture(String key) {
    final spy = onRemoveTexture;
    if (spy != null) {
      spy(key);
    } else {
      super.removeTexture(key);
    }
  }
}

/// TS `filter.isNeutralState = function () {...}` (instance override).
class _NeutralSpyBrightness extends Brightness {
  bool Function()? isNeutralStateOverride;

  @override
  bool isNeutralState([Object? options]) =>
      isNeutralStateOverride?.call() ?? super.isNeutralState(options);
}

/// TS fake `CanvasRenderingContext2D` `{ drawImage(...args) {...} }`.
web.CanvasRenderingContext2D _fakeCtx(
    void Function(num sx, num sy, num sw, num sh) drawImage) {
  final ctx = JSObject();
  ctx['drawImage'] = ((JSAny? img, JSNumber sx, JSNumber sy, JSNumber sw,
      JSNumber sh, JSAny? dx, JSAny? dy, JSAny? dw, JSAny? dh) {
    drawImage(
        sx.toDartDouble, sy.toDartDouble, sw.toDartDouble, sh.toDartDouble);
  }).toJS;
  return ctx as web.CanvasRenderingContext2D;
}

/// TS fake `_element` `{ naturalWidth: 200, height: 200 }`.
ImageSource _fakeElement() {
  final el = JSObject();
  el['naturalWidth'] = 200.toJS;
  el['height'] = 200.toJS;
  return el as ImageSource;
}

void main() {
  group('FabricImage', () {
    group('Svg export', () {
      test('It exports an svg with styles for an image with stroke', () {
        final imgElement = _newImage(200, 200);
        final img = FabricImage(imgElement, {
          'left': 83.5,
          'top': 83.5,
          'cropX': 10,
          'cropY': 10,
          'width': 150,
          'height': 150,
          'stroke': 'red',
          'strokeWidth': 11,
          'shadow': Shadow({
            'color': 'rgba(0, 0, 0, 0.5)',
            'blur': 24,
            'offsetX': 0,
            'offsetY': 14,
          }),
        });
        expect(sanitizeSVG(img.toSVG()), _svgExportSnapshot);
      });
    });

    test('ApplyFilter use cacheKey', () {
      final original = getFilterBackend();
      final backend = _SpyFilterBackend();
      setFilterBackend(backend);
      try {
        final img = FabricImage(_newImage(200, 200));
        img.filters = [
          Brightness({'brightness': 0.2})
        ];
        img.applyFilters();
        expect(backend.calls, hasLength(1));
        final call = backend.calls.single;
        expect(call[0], img.filters);
        expect(call[1], img.$originalElement);
        expect(call[2], 200);
        expect(call[3], 200);
        expect(call[4], img.getElement());
        expect(call[5], matches(RegExp(r'^texture\d+$')));
      } finally {
        setFilterBackend(original!);
      }
    });

    // PORT NOTE: the TS spec points `href` at
    // https://design.zaparoo.org/ZapTradingCard.png; the local fixture keeps
    // the intent (parsing `href` / `xlink:href`) without needing network.
    group('SVG import', () {
      test('can import images when xlink:href attribute is set', () async {
        final output = await loadSVGFromString(
            '''<svg viewBox="0 0 745 1040" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
  xml:space="preserve">
  <image zaparoo-no-print="true" xlink:href="$IMG_SRC" width="745" height="1040">
  </image>
</svg>''');
        final image = output.objects[0] as FabricImage;
        expect(image, isA<FabricImage>());
        expect((image.$originalElement! as web.HTMLImageElement).src, IMG_SRC);
      });

      test('can import images when href attribute has no xlink', () async {
        final output = await loadSVGFromString(
            '''<svg viewBox="0 0 745 1040" xmlns="http://www.w3.org/2000/svg" xmlns:xlink="http://www.w3.org/1999/xlink"
  xml:space="preserve">
  <image zaparoo-no-print="true" href="$IMG_SRC" width="745" height="1040">
  </image>
</svg>''');
        final image = output.objects[0] as FabricImage;
        expect(image, isA<FabricImage>());
        expect((image.$originalElement! as web.HTMLImageElement).src, IMG_SRC);
      });
    });

    test('constructor', () async {
      expect(web.HTMLImageElement, isNotNull, reason: 'Image should exist');
      final image = await createImage();
      expect(image, isA<FabricImage>(),
          reason: 'image should be an instance of FabricImage');
      expect(image, isA<FabricObject>(),
          reason: 'image should be an instance of FabricObject');
      expect(image.constructorType, 'Image',
          reason: 'constructor type should be Image');
    });

    test('toObject', () async {
      final image = await createImage();
      image.left = 0;
      image.top = 0;
      final toObject = image.toObject();
      expect(toObject, sameImageObject(REFERENCE_IMG_OBJECT),
          reason: 'toObject should match reference object');
    });

    test('setSrc', () async {
      final image = await createImage();
      image.width = 100;
      image.height = 100;
      image.left = 0;
      image.top = 0;
      expect(image.setSrc, isA<Function>(),
          reason: 'setSrc should be a function');
      expect(image.width, 100, reason: 'width should be 100');
      expect(image.height, 100, reason: 'height should be 100');
      await image.setSrc(IMG_SRC);
      expect(image.width, IMG_WIDTH,
          reason: 'width should be updated to IMG_WIDTH');
      expect(image.height, IMG_HEIGHT,
          reason: 'height should be updated to IMG_HEIGHT');
    });

    test('setSrc with crossOrigin', () async {
      final image = await createImage();
      image.width = 100;
      image.height = 100;
      expect(image.setSrc, isA<Function>(),
          reason: 'setSrc should be a function');
      expect(image.width, 100, reason: 'width should be 100');
      expect(image.height, 100, reason: 'height should be 100');
      await image.setSrc(IMG_SRC, {'crossOrigin': 'anonymous'});
      expect(image.width, IMG_WIDTH,
          reason: 'width should be updated to IMG_WIDTH');
      expect(image.height, IMG_HEIGHT,
          reason: 'height should be updated to IMG_HEIGHT');
      expect(image.getCrossOrigin(), 'anonymous',
          reason: 'setSrc will respect crossOrigin');
    });

    test('toObject with no element', () async {
      final image = await createImage();
      image.left = 0;
      image.top = 0;
      expect(image.toObject, isA<Function>(),
          reason: 'toObject should be a function');
      final toObject = image.toObject();
      expect(toObject, sameImageObject(REFERENCE_IMG_OBJECT),
          reason: 'toObject should match reference object');
    });

    test('toObject with resize filter', () async {
      final image = await createImage();
      image.left = 0;
      image.top = 0;
      expect(image.toObject, isA<Function>(),
          reason: 'toObject should be a function');
      final filter =
          Resize({'resizeType': 'bilinear', 'scaleX': 0.3, 'scaleY': 0.3});
      image.resizeFilter = filter;
      expect(image.resizeFilter, isA<Resize>(),
          reason: 'should inherit from filters.Resize');
      final toObject = image.toObject();
      expect(toObject['resizeFilter'], equals(filter.toObject()),
          reason: 'the filter is in object form now');
      final imageFromObject = await FabricImage.fromObject(toObject);
      final filterFromObj = imageFromObject.resizeFilter!;
      expect(filterFromObj, isA<Resize>(),
          reason: 'should inherit from filters.Resize');
      expect(filterFromObj.toObject(), filter.toObject(),
          reason: 'the filter has been restored');
      expect(filterFromObj.scaleX, 0.3, reason: 'scaleX should be 0.3');
      expect(filterFromObj.scaleY, 0.3, reason: 'scaleY should be 0.3');
      expect(filterFromObj.resizeType, 'bilinear',
          reason: 'resizeType should be bilinear');
    });

    test('toObject with normal filter and resize filter', () async {
      final image = await createImage();
      final filter = Resize({'resizeType': 'bilinear'});
      image.resizeFilter = filter;
      final filterBg = Brightness({'brightness': 0.8});
      image.filters = [filterBg];
      image.scaleX = 0.3;
      image.scaleY = 0.3;
      final toObject = image.toObject();
      expect(toObject['resizeFilter'], equals(filter.toObject()),
          reason: 'the filter is in object form now');
      expect((toObject['filters'] as List)[0], equals(filterBg.toObject()),
          reason: 'the filter is in object form now brightness');
      final imageFromObject = await FabricImage.fromObject(toObject);
      final filterFromObj = imageFromObject.resizeFilter;
      final brightnessFromObj = imageFromObject.filters[0];
      expect(filterFromObj, isA<Resize>(),
          reason: 'should inherit from filters.Resize');
      expect(brightnessFromObj, isA<Brightness>(),
          reason: 'should inherit from filters.Brightness');
    });

    test('toObject with applied resize filter', () async {
      final image = await createImage();
      expect(image.toObject, isA<Function>(),
          reason: 'toObject should be a function');
      final filter =
          Resize({'resizeType': 'bilinear', 'scaleX': 0.2, 'scaleY': 0.2});
      image.filters.add(filter);
      final width = image.width;
      final height = image.height;
      expect(image.filters[0], isA<Resize>(),
          reason: 'should inherit from filters.Resize');
      image.applyFilters();
      expect(image.width, width.floorToDouble(),
          reason: 'width is not changed');
      expect(image.height, height.floorToDouble(),
          reason: 'height is not changed');
      await _poll(() => _toFixed(image.$filterScalingX, 1), 0.2);
      await _poll(() => _toFixed(image.$filterScalingY, 1), 0.2);
      final toObject = image.toObject();
      expect((toObject['filters'] as List)[0], equals(filter.toObject()),
          reason: 'filter should be in object form');
      expect(toObject['width'], width,
          reason: 'width is stored as before filters');
      expect(toObject['height'], height,
          reason: 'height is stored as before filters');
      final imageFromObject = await FabricImage.fromObject(toObject);
      final filterFromObj = imageFromObject.filters[0];
      expect(filterFromObj, isA<Resize>(),
          reason: 'should inherit from filters.Resize');
      expect(filterFromObj.getProperty('scaleY'), 0.2,
          reason: 'scaleY should be 0.2');
      expect(filterFromObj.getProperty('scaleX'), 0.2,
          reason: 'scaleX should be 0.2');
    });

    test('toString', () async {
      final image = await createImage();
      expect(image.toString, isA<Function>(),
          reason: 'toString should be a function');
      expect(image.toString(), '#<Image: { src: "${image.getSrc()}" }>',
          reason: 'toString should return correct string');
    });

    test('toSVG with crop', () async {
      final image = await createImage();
      image.cropX = 1;
      image.cropY = 1;
      image.width -= 2;
      image.height -= 2;
      final expectedSVG = '<g transform="matrix(1 0 0 1 138 55)"  >\n'
          '<clipPath id="imageCrop_1">\n'
          '\t<rect x="-137" y="-54" width="274" height="108" />\n'
          '</clipPath>\n'
          '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$imgSrcUrl" x="-138" y="-55" width="276" height="110" clip-path="url(#imageCrop_1)" ></image>\n'
          '</g>\n';
      expect(image.toSVG(), equalsSVG(expectedSVG),
          reason: 'SVG should match expected output');
    });

    test('hasCrop', () async {
      final image = await createImage();
      expect(image.hasCrop, isA<Function>(),
          reason: 'hasCrop should be a function');
      expect(image.hasCrop(), false, reason: 'standard image has no crop');
      image.cropX = 1;
      expect(image.hasCrop(), true, reason: 'cropX !== 0 gives crop true');
      image.cropX = 0;
      image.cropY = 1;
      expect(image.hasCrop(), true, reason: 'cropY !== 0 gives crop true');
      image.width -= 1;
      expect(image.hasCrop(), true,
          reason: 'width < element.width gives crop true');
      image.width += 1;
      image.height -= 1;
      expect(image.hasCrop(), true,
          reason: 'height < element.height gives crop true');
    });

    test('shouldCache', () async {
      final image = await createImage();
      expect(image.shouldCache(), false,
          reason: 'images do not cache by default');
      image.objectCaching = true;
      expect(image.shouldCache(), true,
          reason: 'objectCaching true enables the cache');
      image.objectCaching = false;
      image.clipPath = Rect();
      expect(image.shouldCache(), true,
          reason: 'clipPath still needs its own cache');
    });

    test('toSVG', () async {
      final image = await createImage();
      expect(image.toSVG, isA<Function>(),
          reason: 'toSVG should be a function');
      final expectedSVG = '<g transform="matrix(1 0 0 1 138 55)"  >\n'
          '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$imgSrcUrl" x="-138" y="-55" width="276" height="110"></image>\n'
          '</g>\n';
      expect(image.toSVG(), equalsSVG(expectedSVG),
          reason: 'SVG should match expected output');
    });

    test('toSVG with imageSmoothing false', () async {
      final image = await createImage();
      image.imageSmoothing = false;
      expect(image.toSVG, isA<Function>(),
          reason: 'toSVG should be a function');
      final expectedSVG = '<g transform="matrix(1 0 0 1 138 55)"  >\n'
          '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$imgSrcUrl" x="-138" y="-55" width="276" height="110" image-rendering="optimizeSpeed"></image>\n'
          '</g>\n';
      expect(image.toSVG(), equalsSVG(expectedSVG),
          reason: 'SVG should match expected output');
    });

    test('toSVG with missing element', () async {
      final image = await createImage();
      // TS: `delete image._element`.
      image.$element = null;
      expect(image.toSVG, isA<Function>(),
          reason: 'toSVG should be a function');
      const expectedSVG = '<g transform="matrix(1 0 0 1 138 55)"  >\n</g>\n';
      expect(image.toSVG(), equalsSVG(expectedSVG),
          reason: 'SVG should match expected output');
    });

    test('getSrc', () async {
      final image = await createImage();
      expect(image.getSrc, isA<Function>(),
          reason: 'getSrc should be a function');
      expect(basename(image.getSrc()), basename(IMG_SRC),
          reason: 'getSrc should return correct basename');
    });

    test('getSrc with srcFromAttribute', () async {
      final image =
          await createImage(src: IMG_SRC, extra: {'srcFromAttribute': true});
      expect(image.getSrc(), IMG_SRC,
          reason: 'getSrc should return IMG_SRC_REL');
    });

    test('getElement', () {
      final elImage = _newImage();
      final image = FabricImage(elImage);
      expect(image.getElement, isA<Function>(),
          reason: 'getElement should be a function');
      expect(image.getElement(), same(elImage),
          reason: 'getElement should return element');
    });

    test('setElement', () async {
      final image = await createImage();
      expect(image.setElement, isA<Function>(),
          reason: 'setElement should be a function');
      final elImage = _newImage();
      expect(image.getElement(), isNot(same(elImage)),
          reason: 'element should not be the same initially');
      image.setElement(elImage);
      expect(image.getElement(), same(elImage),
          reason: 'element should be updated');
      expect(image.$originalElement, same(elImage),
          reason: '_originalElement should be updated');
    });

    test('setElement calls `removeTexture`', () async {
      final keys = <String>[];
      final image = await createImage(
              create: (el, options) => _RemoveTextureSpyImage(el, options))
          as _RemoveTextureSpyImage;
      image.cacheKey = 'TEST';
      // use sinon replace or something one day
      image.onRemoveTexture = keys.add;
      image.setElement(_newImage());
      expect(keys, ['TEST', 'TEST_filtered'],
          reason: 'should try to remove caches');
    });

    test('setElement resets the webgl cache', () async {
      final backend = getFilterBackend();
      if (backend is! WebGLFilterBackend) {
        markTestSkipped('Skip test if WebGL backend is not available');
        return;
      }
      final image = await createImage();
      backend.textureCache[image.cacheKey] =
          backend.createTexture(backend.gl!, 50, 50);
      expect(backend.textureCache[image.cacheKey], isNotNull,
          reason: 'cache should exist');
      image.setElement(_newImage());
      expect(backend.textureCache[image.cacheKey], isNull,
          reason: 'cache should be cleared');
    }, retry: 2);

    test('fromObject', () async {
      expect(FabricImage.fromObject, isA<Function>(),
          reason: 'fromObject should be a function');
      final instance = await FabricImage.fromObject(
          {...REFERENCE_IMG_OBJECT, 'src': IMG_SRC});
      expect(instance, isA<FabricImage>(),
          reason: 'instance should be a FabricImage');
    });

    test('fromObject with clipPath and filters', () async {
      final obj = <String, dynamic>{
        ...REFERENCE_IMG_OBJECT,
        'src': IMG_SRC,
        'clipPath': Rect({'width': 100, 'height': 100}).toObject(),
        'filters': [
          {'type': 'Brightness', 'brightness': 0.1},
        ],
        'resizeFilter': {'type': 'Resize'},
      };
      final instance = await FabricImage.fromObject(obj);
      expect(instance, isA<FabricImage>(),
          reason: 'instance should be a FabricImage');
      expect(instance.clipPath, isA<Rect>(),
          reason: 'clipPath should be a Rect');
      expect(instance.filters, isA<List>(), reason: 'should enliven filters');
      expect(instance.filters.length, 1, reason: 'should enliven filters');
      expect(instance.filters[0], isA<Brightness>(),
          reason: 'should enliven filters');
      expect(instance.resizeFilter, isA<Resize>(),
          reason: 'should enliven resizeFilter');
    });

    test('fromURL', () async {
      expect(FabricImage.fromURL, isA<Function>(),
          reason: 'fromURL should be a function');
      final instance = await FabricImage.fromURL(IMG_SRC);
      expect(instance, isA<FabricImage>(),
          reason: 'instance should be a FabricImage');
      expect(instance.toObject(), sameImageObject(REFERENCE_IMG_OBJECT),
          reason: 'instance object should match reference');
    });

    test('fromURL error', () async {
      expect(FabricImage.fromURL, isA<Function>(),
          reason: 'fromURL should be a function');
      try {
        await FabricImage.fromURL(IMG_URL_NON_EXISTING);
        expect(false, true, reason: 'Should have thrown an error but did not');
      } on TestFailure {
        rethrow;
      } catch (e) {
        expect(e, isA<FabricError>(), reason: 'Should be an Error instance');
      }
    });

    test('apply filters run isNeutralState implementation of filters',
        () async {
      final image = await createImage();
      var run = false;
      image.dirty = false;
      final filter = _NeutralSpyBrightness();
      image.filters = [filter];
      filter.isNeutralStateOverride = () {
        run = true;
        return false;
      };
      expect(run, false, reason: 'isNeutralState did not run yet');
      image.applyFilters();
      expect(run, true, reason: 'isNeutralState did run');
    });

    test('apply filters set the image dirty', () async {
      final image = await createImage();
      image.dirty = false;
      expect(image.dirty, false, reason: 'false apply filter dirty is false');
      image.applyFilters();
      expect(image.dirty, true, reason: 'After apply filter dirty is true');
    });

    test('apply filters reset _element and _filteredEl', () async {
      final image = await createImage();
      final contrast = Contrast({'contrast': 0.5});
      image.applyFilters();
      final element = image.$element;
      final filtered = image.$filteredEl;
      image.filters = <BaseFilter>[contrast];
      image.applyFilters();
      expect(image.$element, isNot(same(element)),
          reason: 'image element has changed');
      expect(image.$filteredEl, isNot(same(filtered)),
          reason: 'image _filteredEl element has changed');
      expect(image.$element, same(image.$filteredEl),
          reason: 'after filtering elements are the same');
    });

    test('apply filters and resize filter', () async {
      final image = await createImage();
      final contrast = Contrast({'contrast': 0.5});
      final resizeFilter = Resize();
      image.filters = <BaseFilter>[contrast];
      image.resizeFilter = resizeFilter;
      final element = image.$element;
      final filtered = image.$filteredEl;
      image.scaleX = 0.4;
      image.scaleY = 0.4;
      image.applyFilters();
      expect(image.$element, isNot(same(element)),
          reason: 'image element has changed');
      expect(image.$filteredEl, isNot(same(filtered)),
          reason: 'image _filteredEl element has changed');
      expect(image.$element, same(image.$filteredEl),
          reason: 'after filtering elements are the same');
      image.applyResizeFilters();
      expect(image.$element, isNot(same(image.$filteredEl)),
          reason: 'after resizing the 2 elements differ');
      expect(_toFixed(image.$lastScaleX, 2), image.scaleX,
          reason: 'after resizing we know how much we scaled');
      expect(_toFixed(image.$lastScaleY, 2), image.scaleY,
          reason: 'after resizing we know how much we scaled');
      image.applyFilters();
      expect(image.$element, same(image.$filteredEl),
          reason: 'after filters again the elements changed');
      expect(image.$lastScaleX, 1, reason: 'lastScale X is reset');
      expect(image.$lastScaleY, 1, reason: 'lastScale Y is reset');
      expect(image.$needsResize(), true, reason: 'resizing is needed again');
    });

    test('apply filters set the image dirty and also the group', () async {
      final image = await createImage();
      final group = Group([image]);
      image.dirty = false;
      group.dirty = false;
      expect(image.dirty, false, reason: 'false apply filter dirty is false');
      expect(group.dirty, false, reason: 'false apply filter dirty is false');
      image.applyFilters();
      expect(image.dirty, true, reason: 'After apply filter dirty is true');
      expect(group.dirty, true, reason: 'After apply filter dirty is true');
    });

    // PORT NOTE: TS calls `FabricImage.prototype._renderFill` with a plain
    // object as `this`; Dart cannot rebind `this`, so a real FabricImage gets
    // the same fields (and a fake `_element` JS object).
    test('_renderFill respects source boundaries crop < 0 and width > elWidth',
        () {
      final image = FabricImage(_newImage());
      image.cropX = -1;
      image.cropY = -1;
      image.$filterScalingX = 1;
      image.$filterScalingY = 1;
      image.width = 300;
      image.height = 300;
      image.$element = _fakeElement();
      var called = false;
      image.$renderFill(_fakeCtx((sx, sy, sw, sh) {
        called = true;
        expect(sx, greaterThanOrEqualTo(0), reason: 'sX should be positive');
        expect(sy, greaterThanOrEqualTo(0), reason: 'sY should be positive');
        expect(sw, lessThanOrEqualTo(200),
            reason: 'sW should not be larger than image width');
        expect(sh, lessThanOrEqualTo(200),
            reason: 'sH should not be larger than image height');
      }));
      expect(called, isTrue);
    });

    test('_renderFill respects source boundaries with crop and scaling', () {
      final image = FabricImage(_newImage());
      image.cropX = 30;
      image.cropY = 30;
      image.$filterScalingX = 0.5;
      image.$filterScalingY = 0.5;
      image.width = 210;
      image.height = 210;
      image.$element = _fakeElement();
      var called = false;
      image.$renderFill(_fakeCtx((sx, sy, sw, sh) {
        called = true;
        expect(sx, 15, reason: 'sX should be cropX * filterScalingX');
        expect(sy, 15, reason: 'sY should be cropY * filterScalingY');
        expect(sw, 105,
            reason:
                'sW will be width * filterScalingX if is < of element width');
        expect(sh, 105,
            reason:
                'sH will be height * filterScalingY if is < of element height');
      }));
      expect(called, isTrue);
    });

    test('crossOrigin propagation', () async {
      final el = _newImage();
      el.crossOrigin = 'anonymous';
      final img = FabricImage(el);
      expect(img.getCrossOrigin(), 'anonymous');
      final objRepr = img.toObject();
      expect(objRepr['crossOrigin'], 'anonymous');
      final el2 = _newImage();
      el2.crossOrigin = 'use-credentials';
      img.setElement(el2);
      expect(el2.crossOrigin, 'use-credentials');
    });

    test('clone keeps equality', () async {
      final src = await createImage();
      final clone = await src.clone();
      expect(clone, isA<FabricImage>());
      expect(clone.toObject(), equals(src.toObject()));
    });

    test('clone keeps width / height of the element', () async {
      final half = await createImage(w: IMG_WIDTH / 2, h: IMG_HEIGHT / 2);
      final clone = await half.clone();
      expect(clone.width, IMG_WIDTH / 2);
      expect(clone.height, IMG_HEIGHT / 2);
    });

    /* 4 ­‑‑ fromObject must not mutate the source -------------------- */
    test('fromObject does not mutate input', () async {
      final brightness = {'type': 'Brightness', 'brightness': 0.1};
      // PORT NOTE: TS passes a Contrast as `resizeFilter` (no runtime type
      // check); in Dart `resizeFilter` is typed `Resize?` (as in the TS
      // typings), so a Resize is used. The assertion (input not mutated) is
      // unaffected.
      final contrast = {'type': 'Resize', 'scaleX': 0.1};
      final obj = <String, dynamic>{
        ...REFERENCE_IMG_OBJECT,
        'src': IMG_SRC,
        'filters': [brightness],
        'resizeFilter': contrast,
      };
      final original = cloneDeepWith(obj, null);
      await FabricImage.fromObject(obj);
      expect(obj, equals(original));
      expect((obj['filters'] as List)[0], same(brightness));
      expect(obj['resizeFilter'], same(contrast));
    });

    test('fromURL with non‑default options', () async {
      final img = await FabricImage.fromURL(
          IMG_SRC, {'crossOrigin': 'use-credentials'});
      expect(img.toObject()['crossOrigin'], 'use-credentials');
    });

    test('consecutive toDataURL calls give identical result', () async {
      final img = await createImage();
      final d1 = img.toDataURL();
      final d2 = img.toDataURL();
      final d3 = img.toDataURL();
      expect(d1, d2);
      expect(d1, d3);
    });

    test('fromElement → imageSmoothing = false', () async {
      final el = createSVGElement('image', {
        'width': '14',
        'height': '17',
        'image-rendering': 'optimizeSpeed',
        'xlink:href': IMAGE_DATA_URL,
      });
      final img = (await FabricImage.fromElement(el))!;
      expect(img.get('imageSmoothing'), false);
    });

    test('fromElement with preserveAspectRatio (larger box)', () async {
      final el = makeImageElement({
        'width': '140',
        'height': '170',
        'xlink:href': IMAGE_DATA_URL,
      });
      final img = (await FabricImage.fromElement(el))!;
      removeTransformMatrixForSvgParsing(
          img, img.parsePreserveAspectRatioAttribute());
      expect(img.width, 14);
      expect(img.height, 17);
      expect(img.scaleX, 10);
      expect(img.scaleY, 10);
    });

    const paCases = [
      ['xMidYMid meet', 35, 85, 70, 170],
      ['xMidYMax meet', 35, 127.5, 70, 170],
      ['xMidYMin meet', 35, 42.5, 70, 170],
      ['xMinYMin meet', 35, 42.5, 140, 85], // vertical bbox
      ['xMidYMin meet', 70, 42.5, 140, 85],
      ['xMaxYMin meet', 105, 42.5, 140, 85],
    ];
    for (final c in paCases) {
      final pr = c[0] as String;
      final expLeft = c[1], expTop = c[2], w = c[3], h = c[4];
      test('fromElement preserveAspectRatio $pr', () async {
        final el = makeImageElement({
          'x': '0',
          'y': '0',
          'width': '$w',
          'height': '$h',
          'preserveAspectRatio': pr,
          'xlink:href': IMAGE_DATA_URL,
        });
        final img = (await FabricImage.fromElement(el))!;
        removeTransformMatrixForSvgParsing(
            img, img.parsePreserveAspectRatioAttribute());
        expect(img.left, expLeft);
        expect(img.top, expTop);
        expect(img.scaleX, 5);
        expect(img.scaleY, 5);
      });
    }

    group('attribute injection', () {
      test('source injection', () {
        final element = newImg('javascript:alert(1)');
        final img = FabricImage(element, {'width': 100, 'height': 100});
        final svg = img.toSVG();
        expect(svg, contains('xlink:href="javascript:alert(1)"'));
      });
    });
  });
}
