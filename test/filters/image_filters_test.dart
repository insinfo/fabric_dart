// Port of fabric.js `src/shapes/Image-filters.spec.ts` (filter part).
@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:fabric_dart/src/filters/blend_color.dart';
import 'package:fabric_dart/src/filters/blur.dart';
import 'package:fabric_dart/src/filters/brightness.dart';
import 'package:fabric_dart/src/filters/canvas2d_filter_backend.dart';
import 'package:fabric_dart/src/filters/color_matrix.dart';
import 'package:fabric_dart/src/filters/color_matrix_filters.dart';
import 'package:fabric_dart/src/filters/composed.dart';
import 'package:fabric_dart/src/filters/contrast.dart';
import 'package:fabric_dart/src/filters/convolute.dart';
import 'package:fabric_dart/src/filters/gamma.dart';
import 'package:fabric_dart/src/filters/grayscale.dart';
import 'package:fabric_dart/src/filters/hue_rotation.dart';
import 'package:fabric_dart/src/filters/invert.dart';
import 'package:fabric_dart/src/filters/noise.dart';
import 'package:fabric_dart/src/filters/pixelate.dart';
import 'package:fabric_dart/src/filters/remove_color.dart';
import 'package:fabric_dart/src/filters/resize.dart';
import 'package:fabric_dart/src/filters/saturation.dart';
import 'package:fabric_dart/src/filters/typedefs.dart';
import 'package:fabric_dart/src/filters/vibrance.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final web.HTMLCanvasElement canvas =
    web.document.createElement('canvas') as web.HTMLCanvasElement;
final web.CanvasRenderingContext2D context =
    canvas.getContext('2d')! as web.CanvasRenderingContext2D;

web.ImageData _imageData(int w, int h, List<int> values) {
  final imageData = context.createImageData(w.toJS, h);
  imageData.data.toDart.setAll(0, values);
  return imageData;
}

web.ImageData _createImageData() =>
    _imageData(3, 1, [200, 100, 50, 1, 30, 255, 10, 1, 255, 255, 3, 1]);

/// TS passes `{ imageData }` / `{ imageData, ctx }` cast to T2DPipelineState.
T2DPipelineState _state(web.ImageData imageData) => T2DPipelineState(
      sourceWidth: imageData.width,
      sourceHeight: imageData.height,
      filterBackend: Canvas2dFilterBackend(),
      canvasEl: canvas,
      imageData: imageData,
      originalEl: canvas,
      ctx: context,
    );

List<int> _data(T2DPipelineState s) => s.imageData.data.toDart.toList();

void main() {
  group('Brightness', () {
    test('properties', () {
      final filter = Brightness();
      expect(filter.type, 'Brightness');
      expect(filter.brightness, 0);
      final filter2 = Brightness({'brightness': 0.12});
      expect(filter2.brightness, 0.12);
    });

    test('applyTo2d values', () {
      final filter = Brightness({'brightness': 0.2});
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(
          _data(options), [251, 151, 101, 1, 81, 255, 61, 1, 255, 255, 54, 1]);
    });

    test('toObject / toJSON', () {
      final filter = Brightness();
      expect(jsonEncode(filter.toObject()),
          '{"type":"Brightness","brightness":0}');
      filter.brightness = 100;
      expect(jsonEncode(filter.toObject()),
          '{"type":"Brightness","brightness":100}');
      expect(jsonEncode(filter.toJSON()),
          '{"type":"Brightness","brightness":100}');
    });

    test('fromObject', () async {
      final filter = Brightness();
      final newFilter = await Brightness.fromObject(filter.toObject());
      expect(newFilter, isA<Brightness>());
      expect(newFilter.toObject(), filter.toObject());
    });

    test('isNeutralState', () {
      final filter = Brightness();
      expect(filter.isNeutralState(), isTrue);
      filter.brightness = 0.15;
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('Composed', () {
    test('properties / toObject', () {
      final filter = Composed();
      expect(filter.type, 'Composed');
      expect(
          jsonEncode(filter.toObject()), '{"type":"Composed","subFilters":[]}');
      expect(
          jsonEncode(filter.toJSON()), '{"type":"Composed","subFilters":[]}');
    });

    test('toObject with subfilters', () {
      final filter = Composed();
      final brightness = Brightness();
      final contrast = Contrast();
      filter.subFilters.add(brightness);
      filter.subFilters.add(contrast);
      final object = filter.toObject();
      final subFilters = object['subFilters'] as List;
      expect(subFilters.length, 2);
      expect(subFilters[0], brightness.toObject());
      expect(subFilters[1], contrast.toObject());
    });

    test('fromObject', () async {
      final filter = Composed();
      final restored = await Composed.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
    });

    test('fromObject with subfilters', () async {
      final filter = Composed();
      filter.subFilters.add(Brightness());
      filter.subFilters.add(Contrast());
      final newFilter = await Composed.fromObject(filter.toObject());
      expect(newFilter, isA<Composed>());
      expect(newFilter.subFilters[0], isA<Brightness>());
      expect(newFilter.subFilters[1], isA<Contrast>());
    });

    test('isNeutralState', () {
      final filter = Composed();
      filter.subFilters.add(Brightness());
      filter.subFilters.add(Contrast());
      expect(filter.isNeutralState(), isTrue);
      (filter.subFilters[0] as Brightness).brightness = 0.15;
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('ColorMatrix', () {
    test('properties', () {
      final filter = ColorMatrix();
      expect(filter.type, 'ColorMatrix');
      expect(filter.matrix,
          [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0]);
      final filter2 = ColorMatrix({
        'matrix': [
          0,
          1,
          0,
          0,
          0.2,
          0,
          0,
          1,
          0,
          0.1,
          1,
          0,
          0,
          0,
          0.3,
          0,
          0,
          0,
          1,
          0
        ],
      });
      expect(filter2.matrix,
          [0, 1, 0, 0, 0.2, 0, 0, 1, 0, 0.1, 1, 0, 0, 0, 0.3, 0, 0, 0, 1, 0]);
    });

    test('applyTo2d values', () {
      final filter = ColorMatrix({
        'matrix': [
          0,
          1,
          0,
          0,
          0.2,
          0,
          0,
          1,
          0,
          0.1,
          1,
          0,
          0,
          0,
          0.3,
          0,
          0,
          0,
          1,
          0
        ],
      });
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(
          _data(options), [151, 76, 255, 1, 255, 36, 106, 1, 255, 28, 255, 1]);
    });

    test('toObject / toJSON', () {
      final filter = ColorMatrix();
      expect(jsonEncode(filter.toObject()),
          '{"type":"ColorMatrix","matrix":[1,0,0,0,0,0,1,0,0,0,0,0,1,0,0,0,0,0,1,0],"colorsOnly":true}');
      filter.matrix = [
        0,
        1,
        0,
        0,
        0.2,
        0,
        0,
        1,
        0,
        0.1,
        1,
        0,
        0,
        0,
        0.3,
        0,
        0,
        0,
        1,
        0
      ];
      expect(jsonEncode(filter.toObject()),
          '{"type":"ColorMatrix","matrix":[0,1,0,0,0.2,0,0,1,0,0.1,1,0,0,0,0.3,0,0,0,1,0],"colorsOnly":true}');
      filter.colorsOnly = false;
      expect(jsonEncode(filter.toJSON()),
          '{"type":"ColorMatrix","matrix":[0,1,0,0,0.2,0,0,1,0,0.1,1,0,0,0,0.3,0,0,0,1,0],"colorsOnly":false}');
    });

    test('fromObject', () async {
      final filter = ColorMatrix();
      final restored = await ColorMatrix.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
    });
  });

  group('HueRotation', () {
    test('properties', () {
      final filter = HueRotation();
      expect(filter.type, 'HueRotation');
      expect(filter.rotation, 0);
      expect(HueRotation({'rotation': 0.5}).rotation, 0.5);
    });

    test('applyTo2d values', () {
      final filter = HueRotation({'rotation': 0.5});
      final options = _state(_createImageData());
      filter.calculateMatrix();
      filter.applyTo2d(options);
      expect(_data(options), [88, 203, 59, 1, 0, 110, 228, 1, 26, 255, 171, 1]);
    });

    test('toObject / toJSON', () {
      final filter = HueRotation();
      expect(
          jsonEncode(filter.toObject()), '{"type":"HueRotation","rotation":0}');
      filter.rotation = 0.6;
      expect(jsonEncode(filter.toObject()),
          '{"type":"HueRotation","rotation":0.6}');
      filter.rotation = 0.3;
      expect(
          jsonEncode(filter.toJSON()), '{"type":"HueRotation","rotation":0.3}');
    });

    test('fromObject', () async {
      final filter = HueRotation();
      final restored = await HueRotation.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
    });

    test('isNeutralState', () {
      final filter = HueRotation();
      expect(filter.isNeutralState(), isTrue);
      filter.rotation = 0.6;
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('Contrast', () {
    test('applyTo2d values', () {
      final filter = Contrast({'contrast': 0.2});
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(_data(options), [236, 86, 11, 1, 0, 255, 0, 1, 255, 255, 0, 1]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = Contrast();
      expect(jsonEncode(filter.toObject()), '{"type":"Contrast","contrast":0}');
      expect(filter.isNeutralState(), isTrue);
      filter.contrast = 100;
      expect(jsonEncode(filter.toJSON()), '{"type":"Contrast","contrast":100}');
      expect(filter.isNeutralState(), isFalse);
      final restored = await Contrast.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(Contrast({'contrast': 0.12}).contrast, 0.12);
    });
  });

  group('Saturation', () {
    test('applyTo2d values', () {
      final filter = Saturation({'saturation': 0.2});
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(_data(options), [200, 80, 20, 1, 0, 255, 0, 1, 255, 255, 0, 1]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = Saturation();
      expect(jsonEncode(filter.toObject()),
          '{"type":"Saturation","saturation":0}');
      expect(filter.isNeutralState(), isTrue);
      filter.saturation = 100;
      expect(jsonEncode(filter.toJSON()),
          '{"type":"Saturation","saturation":100}');
      expect(filter.isNeutralState(), isFalse);
      final restored = await Saturation.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
    });
  });

  group('Gamma', () {
    test('properties', () {
      final filter = Gamma();
      expect(filter.type, 'Gamma');
      expect(filter.gamma, [1, 1, 1]);
      expect(
          Gamma({
            'gamma': [0.1, 0.5, 1.3]
          }).gamma,
          [0.1, 0.5, 1.3]);
    });

    test('applyTo2d values', () {
      final filter = Gamma({
        'gamma': [0.1, 0.5, 1.3]
      });
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(_data(options), [22, 39, 72, 1, 0, 255, 21, 1, 255, 255, 8, 1]);
    });

    test('toObject / toJSON', () {
      final filter = Gamma();
      expect(jsonEncode(filter.toObject()), '{"type":"Gamma","gamma":[1,1,1]}');
      filter.gamma = [0.1, 0.5, 1.3];
      expect(jsonEncode(filter.toObject()),
          '{"type":"Gamma","gamma":[0.1,0.5,1.3]}');
      filter.gamma = [1.5, 1.5, 1.5];
      expect(jsonEncode(filter.toJSON()),
          '{"type":"Gamma","gamma":[1.5,1.5,1.5]}');
    });

    test('fromObject / isNeutralState', () async {
      final filter = Gamma();
      final restored = await Gamma.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isTrue);
      filter.gamma = [1.5, 1.5, 1.5];
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('Convolute', () {
    test('properties', () {
      final filter = Convolute();
      expect(filter.type, 'Convolute');
      expect(filter.opaque, isFalse);
      expect(filter.matrix, [0, 0, 0, 0, 1, 0, 0, 0, 0]);
      final filter2 = Convolute({
        'opaque': 0.5,
        'matrix': [1, -1, 1, 0, 1, 0, 0, 0, 0],
      });
      expect(filter2.matrix, [1, -1, 1, 0, 1, 0, 0, 0, 0]);
    });

    test('applyTo2d keeps alpha when the filter is opaque', () {
      final filter = Convolute({'opaque': true});
      final options = _state(_imageData(1, 1, [10, 20, 30, 40]));
      filter.applyTo2d(options);
      expect(_data(options), [10, 20, 30, 40]);
    });

    test('applyTo2d convolves alpha when the filter is not opaque', () {
      final filter = Convolute({
        'matrix': [0, 0, 0, 0, 1, 0.5, 0, 0, 0],
      });
      final options =
          _state(_imageData(2, 1, [10, 20, 30, 40, 50, 60, 70, 80]));
      filter.applyTo2d(options);
      expect(_data(options), [35, 50, 65, 80, 50, 60, 70, 80]);
    });

    test('toObject / toJSON / fromObject', () async {
      final filter = Convolute({'opaque': true});
      expect(jsonEncode(filter.toObject()),
          '{"type":"Convolute","opaque":true,"matrix":[0,0,0,0,1,0,0,0,0]}');
      expect(jsonEncode(filter.toJSON()),
          '{"type":"Convolute","opaque":true,"matrix":[0,0,0,0,1,0,0,0,0]}');
      final restored = await Convolute.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
    });

    test('getCacheKey', () {
      expect(Convolute().getCacheKey(), 'Convolute_3_0');
      expect(Convolute({'opaque': true}).getCacheKey(), 'Convolute_3_1');
    });
  });

  group('Grayscale', () {
    final cases = <String, List<int>>{
      'average': [117, 117, 117, 1, 98, 98, 98, 1, 171, 171, 171, 1],
      'lightness': [125, 125, 125, 1, 132, 132, 132, 1, 129, 129, 129, 1],
      'luminosity': [118, 118, 118, 1, 191, 191, 191, 1, 237, 237, 237, 1],
    };
    cases.forEach((mode, expected) {
      test('applyTo2d values Grayscale $mode', () {
        final filter = Grayscale({'mode': mode});
        final options = _state(_createImageData());
        filter.applyTo2d(options);
        expect(_data(options), expected);
      });
    });

    test('toObject / fromObject / isNeutralState', () async {
      expect(jsonEncode(Grayscale({'mode': 'lightness'}).toObject()),
          '{"type":"Grayscale","mode":"lightness"}');
      final filter = Grayscale();
      expect(
          jsonEncode(filter.toJSON()), '{"type":"Grayscale","mode":"average"}');
      final restored = await Grayscale.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('Invert', () {
    test('applyTo2d values Invert', () {
      final filter = Invert();
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(_data(options), [55, 155, 205, 1, 225, 0, 245, 1, 0, 0, 252, 1]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = Invert();
      expect(jsonEncode(filter.toObject()),
          '{"type":"Invert","alpha":false,"invert":true}');
      expect(jsonEncode(Invert({'alpha': true}).toJSON()),
          '{"type":"Invert","alpha":true,"invert":true}');
      final restored = await Invert.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
      filter.invert = false;
      expect(filter.isNeutralState(), isTrue);
    });
  });

  group('Noise', () {
    test('toObject / fromObject / isNeutralState', () async {
      final filter = Noise();
      expect(filter.noise, 0);
      expect(Noise({'noise': 200}).noise, 200);
      expect(jsonEncode(filter.toObject()), '{"type":"Noise","noise":0}');
      expect(filter.isNeutralState(), isTrue);
      filter.noise = 100;
      expect(jsonEncode(filter.toJSON()), '{"type":"Noise","noise":100}');
      expect(filter.isNeutralState(), isFalse);
      final restored = await Noise.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
    });
  });

  group('Pixelate', () {
    test('applyTo2d values Pixelate', () {
      final filter = Pixelate({'blocksize': 2});
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(
          _data(options), [200, 100, 50, 1, 200, 100, 50, 1, 255, 255, 3, 1]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = Pixelate();
      expect(filter.blocksize, 4);
      expect(Pixelate({'blocksize': 8}).blocksize, 8);
      expect(
          jsonEncode(filter.toObject()), '{"type":"Pixelate","blocksize":4}');
      final restored = await Pixelate.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
      filter.blocksize = 1;
      expect(filter.isNeutralState(), isTrue);
    });
  });

  group('RemoveColor', () {
    test('properties', () {
      final filter = RemoveColor();
      expect(filter.type, 'RemoveColor');
      expect(filter.distance, 0.02);
      expect(filter.color, '#FFFFFF');
      final filter2 = RemoveColor({'distance': 0.6, 'color': '#FF0000'});
      expect(filter2.distance, 0.6);
      expect(filter2.color, '#FF0000');
    });

    test('applyTo2d with color', () {
      final filter = RemoveColor({'color': '#C86432'});
      final options = _state(_createImageData());
      filter.applyTo2d(options);
      expect(_data(options), [200, 100, 50, 0, 30, 255, 10, 1, 255, 255, 3, 1]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = RemoveColor();
      expect(jsonEncode(filter.toObject()),
          '{"type":"RemoveColor","color":"#FFFFFF","distance":0.02,"useAlpha":false}');
      final filter2 = RemoveColor({'color': 'blue', 'useAlpha': true});
      expect(jsonEncode(filter2.toJSON()),
          '{"type":"RemoveColor","color":"blue","distance":0.02,"useAlpha":true}');
      final restored = await RemoveColor.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('Sepia', () {
    test('properties / toObject / fromObject', () async {
      final filter = Sepia();
      expect(filter.type, 'Sepia');
      expect(filter, isA<ColorMatrix>());
      expect(filter.colorsOnly, isFalse);
      expect(filter.matrix, Sepia.defaults['matrix']);
      expect(
          jsonEncode(filter.toObject()), '{"type":"Sepia","colorsOnly":false}');
      expect(
          jsonEncode(filter.toJSON()), '{"type":"Sepia","colorsOnly":false}');
      final restored = await Sepia.fromObject(filter.toObject());
      expect(restored, isA<Sepia>());
      expect(restored.toObject(), filter.toObject());
      expect(restored.matrix, filter.matrix);
      expect(filter.isNeutralState(), isFalse);
    });

    test('createColorMatrixFilter', () async {
      final entry =
          createColorMatrixFilter('MyMatrix', List<double>.filled(20, 0.5));
      final filter = (entry.create as dynamic)({'colorsOnly': true})
          as CustomColorMatrixFilter;
      expect(filter.type, 'MyMatrix');
      expect(filter.matrix, List<double>.filled(20, 0.5));
      expect(filter.toObject(), {'type': 'MyMatrix', 'colorsOnly': true});
      final restored = await entry.fromObject!(filter.toObject());
      expect((restored as ColorMatrix).type, 'MyMatrix');
    });
  });

  group('Resize', () {
    test('properties', () {
      final filter = Resize();
      expect(filter.type, 'Resize');
      expect(filter.resizeType, 'hermite');
      expect(filter.lanczosLobes, 3);
      expect(filter.scaleX, 1);
      expect(filter.scaleY, 1);
      final filter2 = Resize({
        'resizeType': 'bilinear',
        'scaleX': 0.3,
        'scaleY': 0.3,
      });
      expect(filter2.resizeType, 'bilinear');
      expect(filter2.scaleX, 0.3);
      expect(filter2.scaleY, 0.3);
    });

    test('toObject / fromObject / isNeutralState', () async {
      final filter = Resize();
      expect(jsonEncode(filter.toObject()),
          '{"type":"Resize","resizeType":"hermite","scaleX":1,"scaleY":1,"lanczosLobes":3}');
      filter.resizeType = 'bilinear';
      expect(jsonEncode(filter.toJSON()),
          '{"type":"Resize","resizeType":"bilinear","scaleX":1,"scaleY":1,"lanczosLobes":3}');
      filter.scaleX = 0.8;
      filter.scaleY = 0.8;
      final restored = await Resize.fromObject(filter.toObject());
      expect(restored, isA<Resize>());
      expect(restored.toObject(), filter.toObject());
      expect(Resize().isNeutralState(), isTrue);
      expect(filter.isNeutralState(), isFalse);
    });

    for (final type in ['hermite', 'bilinear', 'lanczos', 'sliceHack']) {
      test('applyTo2d $type halves the image', () {
        final values = <int>[];
        for (var i = 0; i < 16; i++) {
          values.addAll([200, 100, 50, 255]);
        }
        final options = _state(_imageData(4, 4, values));
        Resize({'resizeType': type, 'scaleX': 0.5, 'scaleY': 0.5})
            .applyTo2d(options);
        expect(options.imageData.width, 2);
        expect(options.imageData.height, 2);
        final data = _data(options);
        expect(data.length, 16);
        // a uniform opaque image stays uniform (except for edge NaN reads).
        expect(data.sublist(0, 4), [200, 100, 50, 255]);
      });
    }
  });

  group('Blur', () {
    test('isNeutralState', () {
      final filter = Blur();
      expect(filter.isNeutralState(), isTrue);
      filter.blur = 0.3;
      expect(filter.isNeutralState(), isFalse);
    });

    test('applyTo2d keeps a uniform image unchanged', () {
      final values = <int>[];
      for (var i = 0; i < 9; i++) {
        values.addAll([10, 20, 30, 255]);
      }
      final options = _state(_imageData(3, 3, values));
      Blur({'blur': 0.5}).applyTo2d(options);
      expect(_data(options).sublist(0, 4), [10, 20, 30, 255]);
    });
  });

  group('Vibrance', () {
    test('constructor', () {
      final filter = Vibrance({'vibrance': 0.6});
      expect(filter.vibrance, 0.6);
      expect(filter.type, 'Vibrance');
    });

    test(
        'applyTo2d adjusts muted color channels and keeps the dominant channel',
        () {
      final filter = Vibrance({'vibrance': 1});
      final options = _state(_imageData(
          3, 1, [200, 100, 50, 255, 30, 255, 10, 255, 10, 20, 30, 255]));
      filter.applyTo2d(options);
      expect(_data(options), [200, 35, 0, 255, 0, 255, 0, 255, 8, 19, 30, 255]);
    });

    test('toObject / fromObject / isNeutralState', () async {
      expect(jsonEncode(Vibrance().toObject()),
          '{"type":"Vibrance","vibrance":0}');
      expect(
          jsonEncode(Vibrance().toJSON()), '{"type":"Vibrance","vibrance":0}');
      final filter = Vibrance({'vibrance': 0.3});
      final restored = await Vibrance.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      filter.vibrance = 0;
      expect(filter.isNeutralState(), isTrue);
      filter.vibrance = 0.5;
      expect(filter.isNeutralState(), isFalse);
    });
  });

  group('BlendColor', () {
    test('constructor', () {
      final filter = BlendColor({'color': 'red'});
      expect(filter.color, 'red');
      expect(filter.type, 'BlendColor');
    });

    test('toObject', () {
      final expected = {
        'type': 'BlendColor',
        'color': '#F95C63',
        'alpha': 1,
        'mode': 'multiply',
      };
      expect(BlendColor().toObject(), expected);
      expect(BlendColor().toJSON(), expected);
    });

    test('fromObject / isNeutralState', () async {
      final filter = BlendColor({'color': 'blue', 'alpha': 0.5});
      final restored = await BlendColor.fromObject(filter.toObject());
      expect(restored.toObject(), filter.toObject());
      expect(filter.isNeutralState(), isFalse);
    });

    test('applyTo2d multiply', () {
      final filter = BlendColor({'color': '#808080', 'mode': 'multiply'});
      final options = _state(_imageData(1, 1, [200, 100, 50, 255]));
      filter.applyTo2d(options);
      expect(_data(options), [100, 50, 25, 255]);
    });
  });

  group('Canvas2dFilterBackend', () {
    test('applyFilters draws the filtered result on the target canvas', () {
      final source =
          web.document.createElement('canvas') as web.HTMLCanvasElement
            ..width = 2
            ..height = 1;
      final sctx = source.getContext('2d')! as web.CanvasRenderingContext2D;
      sctx.putImageData(
          _imageData(2, 1, [200, 100, 50, 255, 30, 255, 10, 255]), 0, 0);
      final target =
          web.document.createElement('canvas') as web.HTMLCanvasElement
            ..width = 2
            ..height = 1;
      final backend = Canvas2dFilterBackend();
      final state = backend.applyFilters([Invert()], source, 2, 1, target);
      expect(state, isNotNull);
      final tctx = target.getContext('2d')! as web.CanvasRenderingContext2D;
      expect(tctx.getImageData(0, 0, 2, 1).data.toDart.toList(),
          [55, 155, 205, 255, 225, 0, 245, 255]);
    });
  });
}
