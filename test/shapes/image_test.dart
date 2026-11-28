// Port of fabric.js `src/shapes/Image.spec.ts` (browser-viable subset).
@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/src/filters/base_filter.dart';
import 'package:fabric_dart/src/filters/brightness.dart';
import 'package:fabric_dart/src/filters/contrast.dart';
import 'package:fabric_dart/src/filters/resize.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/object/fabric_object.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/transform_matrix_removal.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../support/matchers.dart';
import 'shape_test_utils.dart';

/// Served by the test runner next to this test (`test/fixtures`).
final String IMG_SRC =
    Uri.base.resolve('../fixtures/test_image.gif').toString();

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

const String IMAGE_DATA_URL =
    'data:image/png;base64,iVBORw0KGgoAAAANSUhEUgAAAA4AAAARCAYAAADtyJ2fAAAACXBIWXMAAAsSAAALEgHS3X78AAAAGXRFWHRTb2Z0d2FyZQBBZG9iZSBJbWFnZVJlYWR5ccllPAAAAVBJREFUeNqMU7tOBDEMtENuy614/QE/gZBOuvJK+Et6CiQ6JP6ExxWI7bhL1vgVExYKLPmsTTIzjieHd+MZZSBIAJwEyJU0EWaum+lNljRux3O6nl70Gx/GUwUeyYcDJWZNhMK1aEXYe95Mz4iP44kDTRUZSWSq1YEHri0/HZxXfGSFBN+qDEJTrNI+QXRBviZ7eWCQgjsg+IHiHYB30MhqUxwcmH1Arc2kFDwkBldeFGJLPqs/AbbF2dWgUym6Z2Tb6RVzYxG1wUnmaNcOonZiU0++l6C7FzoQY42g3+8jz+GZ+dWMr1rRH0OjAFhPO+VJFx/vWDqPmk8H97CGBUYUiqAGW0PVe1+aX8j2Ll0tgHtvLx6AK9Tu1ZTFTQ0ojChqGD4qkOzeAuzVfgzsaTym1ClS+IdwtQCFooQMBTumNun1H6Bfcc9/MUn4R3wJMAAZH6MmA4ht4gAAAABJRU5ErkJggg==';

web.HTMLImageElement newImg([String? src]) {
  final img = web.document.createElement('img') as web.HTMLImageElement;
  img.src = src ?? IMG_SRC;
  return img;
}

Future<FabricImage> createImage({
  double? w,
  double? h,
  String? src,
  Map<String, dynamic> extra = const {},
}) async {
  final el = newImg(src);
  if (!el.complete) {
    try {
      await el.decode().toDart;
    } catch (_) {
      // TS resolves with a rejected promise; the image stays unloaded.
    }
  }
  return FabricImage(el, {
    'top': h != null ? h / 2 : IMG_HEIGHT / 2,
    'left': w != null ? w / 2 : IMG_WIDTH / 2,
    'width': w ?? IMG_WIDTH,
    'height': h ?? IMG_HEIGHT,
    ...extra,
  });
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

void main() {
  group('FabricImage', () {
    test('constructor', () async {
      final image = await createImage();
      expect(image, isA<FabricImage>());
      expect(image, isA<FabricObject>());
      expect(image.constructorType, 'Image');
    });

    test('toObject', () async {
      final image = await createImage();
      image.left = 0;
      image.top = 0;
      expect(image.toObject(), sameImageObject(REFERENCE_IMG_OBJECT));
    });

    test('setSrc', () async {
      final image = await createImage();
      image.width = 100;
      image.height = 100;
      expect(image.width, 100);
      expect(image.height, 100);
      await image.setSrc(IMG_SRC);
      expect(image.width, IMG_WIDTH);
      expect(image.height, IMG_HEIGHT);
    });

    test('setSrc with crossOrigin', () async {
      final image = await createImage();
      image.width = 100;
      image.height = 100;
      await image.setSrc(IMG_SRC, {'crossOrigin': 'anonymous'});
      expect(image.width, IMG_WIDTH);
      expect(image.height, IMG_HEIGHT);
      expect(image.getCrossOrigin(), 'anonymous');
    });

    test('toObject with resize filter', () async {
      final image = await createImage();
      image.left = 0;
      image.top = 0;
      final filter =
          Resize({'resizeType': 'bilinear', 'scaleX': 0.3, 'scaleY': 0.3});
      image.resizeFilter = filter;
      final toObject = image.toObject();
      expect(toObject['resizeFilter'], equals(filter.toObject()));
      final imageFromObject = await FabricImage.fromObject(toObject);
      expect(imageFromObject.resizeFilter, isA<Resize>());
      expect(imageFromObject.resizeFilter!.scaleX, 0.3);
    });

    test('toString', () async {
      final image = await createImage();
      expect(image.toString(), '#<Image: { src: "${image.getSrc()}" }>');
    });

    test('toSVG with crop', () async {
      final image = await createImage();
      image.cropX = 1;
      image.cropY = 1;
      image.width -= 2;
      image.height -= 2;
      expect(
        image.toSVG(),
        equalsSVG('<g transform="matrix(1 0 0 1 138 55)"  >\n'
            '<clipPath id="imageCrop_1">\n'
            '\t<rect x="-137" y="-54" width="274" height="108" />\n'
            '</clipPath>\n'
            '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$IMG_SRC" x="-138" y="-55" width="276" height="110" clip-path="url(#imageCrop_1)" ></image>\n'
            '</g>\n'),
      );
    });

    test('hasCrop', () async {
      final image = await createImage();
      expect(image.hasCrop(), isFalse, reason: 'standard image has no crop');
      image.cropX = 1;
      expect(image.hasCrop(), isTrue);
      image.cropX = 0;
      image.cropY = 1;
      expect(image.hasCrop(), isTrue);
      image.width -= 1;
      expect(image.hasCrop(), isTrue);
      image.width += 1;
      image.height -= 1;
      expect(image.hasCrop(), isTrue);
    });

    test('shouldCache', () async {
      final image = await createImage();
      expect(image.shouldCache(), isFalse);
      image.objectCaching = true;
      expect(image.shouldCache(), isTrue);
      image.objectCaching = false;
      image.clipPath = Rect();
      expect(image.shouldCache(), isTrue);
    });

    test('toSVG', () async {
      final image = await createImage();
      expect(
        image.toSVG(),
        equalsSVG('<g transform="matrix(1 0 0 1 138 55)"  >\n'
            '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$IMG_SRC" x="-138" y="-55" width="276" height="110"></image>\n'
            '</g>\n'),
      );
    });

    test('toSVG with imageSmoothing false', () async {
      final image = await createImage();
      image.imageSmoothing = false;
      expect(
        image.toSVG(),
        equalsSVG('<g transform="matrix(1 0 0 1 138 55)"  >\n'
            '\t<image style="stroke: none; stroke-width: 0; stroke-dasharray: none; stroke-linecap: butt; stroke-dashoffset: 0; stroke-linejoin: miter; stroke-miterlimit: 4; fill: rgb(0,0,0); fill-rule: nonzero; opacity: 1;"  xlink:href="$IMG_SRC" x="-138" y="-55" width="276" height="110" image-rendering="optimizeSpeed"></image>\n'
            '</g>\n'),
      );
    });

    test('toSVG with missing element', () async {
      final image = await createImage();
      image.$element = null;
      expect(image.toSVG(),
          equalsSVG('<g transform="matrix(1 0 0 1 138 55)"  >\n</g>\n'));
    });

    test('getSrc', () async {
      final image = await createImage();
      expect(basename(image.getSrc()), basename(IMG_SRC));
    });

    test('getSrc with srcFromAttribute', () async {
      final image =
          await createImage(src: IMG_SRC, extra: {'srcFromAttribute': true});
      expect(image.getSrc(), IMG_SRC);
    });

    test('getElement', () {
      final elImage = web.HTMLImageElement();
      final image = FabricImage(elImage);
      expect(
          identical(image.getElement(), elImage) ||
              image.getElement() == elImage,
          isTrue);
    });

    test('setElement', () async {
      final image = await createImage();
      final elImage = web.HTMLImageElement();
      expect(image.getElement() == elImage, isFalse);
      image.setElement(elImage);
      expect(image.getElement() == elImage, isTrue);
      expect(image.$originalElement == elImage, isTrue);
    });

    test('fromObject', () async {
      final instance = await FabricImage.fromObject(
          {...REFERENCE_IMG_OBJECT, 'src': IMG_SRC});
      expect(instance, isA<FabricImage>());
    });

    test('fromObject with clipPath and filters', () async {
      final instance = await FabricImage.fromObject({
        ...REFERENCE_IMG_OBJECT,
        'src': IMG_SRC,
        'clipPath': Rect({'width': 100, 'height': 100}).toObject(),
        'filters': [
          {'type': 'Brightness', 'brightness': 0.1},
        ],
        'resizeFilter': {'type': 'Resize'},
      });
      expect(instance, isA<FabricImage>());
      expect(instance.clipPath, isA<Rect>());
      expect(instance.filters.length, 1);
      expect(instance.filters[0], isA<Brightness>());
      expect(instance.resizeFilter, isA<Resize>());
    });

    test('fromURL', () async {
      final instance = await FabricImage.fromURL(IMG_SRC);
      expect(instance, isA<FabricImage>());
      expect(instance.toObject(), sameImageObject(REFERENCE_IMG_OBJECT));
    });

    test('fromURL error', () async {
      await expectLater(
          FabricImage.fromURL(IMG_URL_NON_EXISTING), throwsA(anything));
    });

    test('apply filters set the image dirty', () async {
      final image = await createImage();
      image.dirty = false;
      image.applyFilters();
      expect(image.dirty, isTrue);
    });

    test('apply filters reset _element and _filteredEl', () async {
      final image = await createImage();
      final contrast = Contrast({'contrast': 0.5});
      image.applyFilters();
      final element = image.$element;
      final filtered = image.$filteredEl;
      image.filters = <BaseFilter>[contrast];
      image.applyFilters();
      expect(image.$element == element, isFalse);
      expect(image.$filteredEl == filtered, isFalse);
      expect(image.$element == image.$filteredEl, isTrue);
    });

    test('crossOrigin propagation', () {
      final el = web.HTMLImageElement();
      el.crossOrigin = 'anonymous';
      final img = FabricImage(el);
      expect(img.getCrossOrigin(), 'anonymous');
      expect(img.toObject()['crossOrigin'], 'anonymous');
    });

    test('clone keeps equality', () async {
      final src = await createImage();
      final clone = await src.clone();
      expect(clone, isA<FabricImage>());
      expect(clone.toObject(), equals(src.toObject()));
    });

    test('clone keeps width / height of the element', () async {
      final half = await createImage(w: IMG_WIDTH / 2, h: IMG_HEIGHT / 2);
      final clone = await half.clone() as FabricImage;
      expect(clone.width, IMG_WIDTH / 2);
      expect(clone.height, IMG_HEIGHT / 2);
    });

    test('fromObject does not mutate input', () async {
      final brightness = {'type': 'Brightness', 'brightness': 0.1};
      // PORT NOTE: TS uses a Contrast as resizeFilter (no runtime types);
      // in Dart `resizeFilter` is typed `Resize?`, so a Resize is used.
      final contrast = {'type': 'Resize', 'scaleX': 0.5};
      final obj = <String, dynamic>{
        ...REFERENCE_IMG_OBJECT,
        'src': IMG_SRC,
        'filters': [brightness],
        'resizeFilter': contrast,
      };
      final keys = obj.keys.toList();
      await FabricImage.fromObject(obj);
      expect(obj.keys.toList(), equals(keys));
      expect(identical((obj['filters'] as List)[0], brightness), isTrue);
      expect(identical(obj['resizeFilter'], contrast), isTrue);
    });

    test('fromURL with non-default options', () async {
      final img = await FabricImage.fromURL(
          IMG_SRC, {'crossOrigin': 'use-credentials'});
      expect(img.toObject()['crossOrigin'], 'use-credentials');
    });

    test('fromElement -> imageSmoothing = false', () async {
      final el = createSVGElement('image', {
        'width': '14',
        'height': '17',
        'image-rendering': 'optimizeSpeed',
        'xlink:href': IMAGE_DATA_URL,
      });
      final img = (await FabricImage.fromElement(el))!;
      expect(img.get('imageSmoothing'), isFalse);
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
      ['xMinYMin meet', 35, 42.5, 140, 85],
      ['xMidYMin meet', 70, 42.5, 140, 85],
      ['xMaxYMin meet', 105, 42.5, 140, 85],
    ];
    for (final c in paCases) {
      test('fromElement preserveAspectRatio ${c[0]} ${c[3]}x${c[4]}', () async {
        final el = makeImageElement({
          'x': '0',
          'y': '0',
          'width': '${c[3]}',
          'height': '${c[4]}',
          'preserveAspectRatio': c[0] as String,
          'xlink:href': IMAGE_DATA_URL,
        });
        final img = (await FabricImage.fromElement(el))!;
        removeTransformMatrixForSvgParsing(
            img, img.parsePreserveAspectRatioAttribute());
        expect(img.left, c[1]);
        expect(img.top, c[2]);
        expect(img.scaleX, 5);
        expect(img.scaleY, 5);
      });
    }

    group('attribute injection', () {
      test('source injection', () {
        final element = newImg('javascript:alert(1)');
        final img = FabricImage(element, {'width': 100, 'height': 100});
        expect(img.toSVG(), contains('xlink:href="javascript:alert(1)"'));
      });
    });
  });
}
