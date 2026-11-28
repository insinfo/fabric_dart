// Port of fabric.js `src/shapes/Image-filters.spec.ts`.
//
// PORT NOTE: the TS spec builds a partial pipeline state
// (`{ imageData } as T2DPipelineState`); in Dart [T2DPipelineState] has
// required fields, so [_state] fills the remaining ones with a scratch canvas.
// `toBeTypeOf('function')` becomes `isA<Function>()` on the method tear-off and
// `toEqual(filter)` (deep own-property equality) becomes [_expectSameFilter]
// (same runtime type + same serialization + same matrix for color matrices).
@TestOn('browser')
library;

import 'dart:convert';
import 'dart:js_interop';

import 'package:fabric_dart/src/filters/base_filter.dart';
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

web.ImageData _createImageData(web.CanvasRenderingContext2D context) {
  final imageData = context.createImageData(3.toJS, 1);
  imageData.data.toDart
      .setAll(0, [200, 100, 50, 1, 30, 255, 10, 1, 255, 255, 3, 1]);
  return imageData;
}

/// TS `{ imageData } as T2DPipelineState` / `{ imageData, ctx: context }`.
T2DPipelineState _state(web.ImageData imageData) => T2DPipelineState(
      sourceWidth: imageData.width,
      sourceHeight: imageData.height,
      filterBackend: Canvas2dFilterBackend(),
      canvasEl: canvas,
      imageData: imageData,
      originalEl: canvas,
      ctx: context,
    );

List<int> _data(web.ImageData imageData) => imageData.data.toDart.toList();

void _expectData(T2DPipelineState options, List<int> expected) {
  final data = _data(options.imageData);
  for (var i = 0; i < 12; i++) {
    expect(data[i], expected[i],
        reason: 'data[$i] should match expected value');
  }
}

/// TS `expect(restoredFilter).toEqual(filter)`.
void _expectSameFilter(BaseFilter actual, BaseFilter expected,
    [String? reason]) {
  expect(actual.runtimeType, expected.runtimeType, reason: reason);
  expect(actual.toObject(), expected.toObject(), reason: reason);
  if (actual is ColorMatrix && expected is ColorMatrix) {
    expect(actual.matrix, expected.matrix, reason: reason);
    expect(actual.colorsOnly, expected.colorsOnly, reason: reason);
  }
}

const List<double> _customMatrix = [
  0, 1, 0, 0, 0.2, 0, 0, 1, 0, 0.1, 1, 0, 0, 0, 0.3, 0, 0, 0, 1, 0, //
];

void main() {
  group('Image filters', () {
    group('Brightness', () {
      test('constructor', () {
        expect(Brightness, isNotNull, reason: 'Brightness filter should exist');
        final filter = Brightness();
        expect(filter, isA<Brightness>(),
            reason: 'should inherit from Brightness');
      });

      test('properties', () {
        final filter = Brightness();
        expect(filter.type, 'Brightness', reason: 'type should be Brightness');
        expect(filter.brightness, 0, reason: 'default brightness should be 0');
        final filter2 = Brightness({'brightness': 0.12});
        expect(filter2.brightness, 0.12,
            reason: 'brightness should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Brightness();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values', () {
        final filter = Brightness({'brightness': 0.2});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [251, 151, 101, 1, 81, 255, 61, 1, 255, 255, 54, 1]);
      });

      test('toObject', () {
        final filter = Brightness();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Brightness","brightness":0}');
        filter.brightness = 100;
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Brightness","brightness":100}');
      });

      test('toJSON', () {
        final filter = Brightness();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Brightness","brightness":0}');
        filter.brightness = 100;
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Brightness","brightness":100}');
      });

      test('fromObject', () async {
        final filter = Brightness();
        final object = filter.toObject();
        final newFilter = await Brightness.fromObject(object);
        _expectSameFilter(
            newFilter, filter, 'enlived filter should match original');
      });

      test('isNeutralState', () {
        final filter = Brightness();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when brightness is 0');
        filter.brightness = 0.15;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when brightness changes');
      });
    });

    group('Composed', () {
      test('constructor', () {
        expect(Composed, isNotNull, reason: 'Composed filter should exist');
        final filter = Composed();
        expect(filter, isA<Composed>(), reason: 'should inherit from Composed');
      });

      test('properties', () {
        final filter = Composed();
        expect(filter.type, 'Composed', reason: 'type should be Composed');
      });

      test('toObject', () {
        final filter = Composed();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Composed","subFilters":[]}');
      });

      test('toObject with subfilters', () {
        final filter = Composed();
        final brightness = Brightness();
        final contrast = Contrast();
        filter.subFilters.add(brightness);
        filter.subFilters.add(contrast);
        final contrastObj = contrast.toObject();
        final brightnessObj = brightness.toObject();
        final object = filter.toObject();
        final subFilters = object['subFilters'] as List;
        expect(subFilters.length, 2, reason: 'there should be 2 subfilters');
        expect(subFilters[0], brightnessObj,
            reason: 'the first subfilter should be serialized');
        expect(subFilters[1], contrastObj,
            reason: 'the second subfilter should be serialized');
      });

      test('toJSON', () {
        final filter2 = Composed();
        expect(filter2.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter2.toJSON();
        expect(jsonEncode(json), '{"type":"Composed","subFilters":[]}');
      });

      test('fromObject', () async {
        final filter = Composed();
        final object = filter.toObject();
        final restoredFilters = await Composed.fromObject(object);
        _expectSameFilter(
            restoredFilters, filter, 'restored filter should match original');
      });

      test('fromObject with subfilters', () async {
        final filter = Composed();
        final brightness = Brightness();
        final contrast = Contrast();
        filter.subFilters.add(brightness);
        filter.subFilters.add(contrast);
        final toObject = filter.toObject();
        final newFilter = await Composed.fromObject(toObject);
        expect(newFilter, isA<Composed>(),
            reason: 'should inherit from Composed');
        expect(newFilter.subFilters[0], isA<Brightness>(),
            reason: 'should inherit from Brightness');
        expect(newFilter.subFilters[1], isA<Contrast>(),
            reason: 'should inherit from Contrast');
      });

      test('isNeutralState', () {
        final filter = Composed();
        final brightness = Brightness();
        final contrast = Contrast();
        filter.subFilters.add(brightness);
        filter.subFilters.add(contrast);
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when all filters are neutral');
        (filter.subFilters[0] as Brightness).brightness = 0.15;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when one subfilter changes');
      });
    });

    group('ColorMatrix', () {
      test('constructor', () {
        expect(ColorMatrix, isNotNull,
            reason: 'ColorMatrix filter should exist');
        final filter = ColorMatrix();
        expect(filter, isA<ColorMatrix>(),
            reason: 'should inherit from ColorMatrix');
      });

      test('properties', () {
        final filter = ColorMatrix();
        expect(filter.type, 'ColorMatrix',
            reason: 'type should be ColorMatrix');
        expect(filter.matrix,
            [1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0, 0, 0, 0, 0, 1, 0],
            reason: 'default matrix should match expected values');
        final filter2 = ColorMatrix({'matrix': _customMatrix});
        expect(filter2.matrix, _customMatrix,
            reason: 'matrix should match constructor value');
      });

      test('applyTo2d', () {
        final filter = ColorMatrix();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values', () {
        final filter = ColorMatrix({'matrix': _customMatrix});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [151, 76, 255, 1, 255, 36, 106, 1, 255, 28, 255, 1]);
      });

      test('toObject', () {
        final filter = ColorMatrix();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"ColorMatrix","matrix":[1,0,0,0,0,0,1,0,0,0,0,0,1,0,0,0,0,0,1,0],"colorsOnly":true}');
        filter.matrix = List.of(_customMatrix);
        object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"ColorMatrix","matrix":[0,1,0,0,0.2,0,0,1,0,0.1,1,0,0,0,0.3,0,0,0,1,0],"colorsOnly":true}');
      });

      test('toJSON', () {
        final filter = ColorMatrix();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json),
            '{"type":"ColorMatrix","matrix":[1,0,0,0,0,0,1,0,0,0,0,0,1,0,0,0,0,0,1,0],"colorsOnly":true}');
        filter.matrix = List.of(_customMatrix);
        filter.colorsOnly = false;
        json = filter.toJSON();
        expect(jsonEncode(json),
            '{"type":"ColorMatrix","matrix":[0,1,0,0,0.2,0,0,1,0,0.1,1,0,0,0,0.3,0,0,0,1,0],"colorsOnly":false}');
      });

      test('fromObject', () async {
        final filter = ColorMatrix();
        final object = filter.toObject();
        final restoredFilter = await ColorMatrix.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });
    });

    group('HueRotation', () {
      test('constructor', () {
        expect(HueRotation, isNotNull,
            reason: 'HueRotation filter should exist');
        final filter = HueRotation();
        expect(filter, isA<ColorMatrix>(),
            reason: 'should inherit from ColorMatrix');
        expect(filter, isA<HueRotation>(),
            reason: 'should inherit from HueRotation');
      });

      test('properties', () {
        final filter = HueRotation();
        expect(filter.type, 'HueRotation',
            reason: 'type should be HueRotation');
        expect(filter.rotation, 0, reason: 'default rotation should be 0');
        final filter2 = HueRotation({'rotation': 0.5});
        expect(filter2.rotation, 0.5,
            reason: 'rotation should match constructor value');
      });

      test('applyTo2d', () {
        final filter = HueRotation();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values', () {
        final filter = HueRotation({'rotation': 0.5});
        final options = _state(_createImageData(context));
        filter.calculateMatrix();
        filter.applyTo2d(options);
        _expectData(options, [88, 203, 59, 1, 0, 110, 228, 1, 26, 255, 171, 1]);
      });

      test('toObject', () {
        final filter = HueRotation();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"HueRotation","rotation":0}');
        filter.rotation = 0.6;
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"HueRotation","rotation":0.6}');
      });

      test('toJSON', () {
        final filter = HueRotation();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"HueRotation","rotation":0}');
        filter.rotation = 0.3;
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"HueRotation","rotation":0.3}');
      });

      test('fromObject', () async {
        final filter = HueRotation();
        final object = filter.toObject();
        final restoredFilter = await HueRotation.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = HueRotation();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when rotation is 0');
        filter.rotation = 0.6;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when rotation changes');
      });
    });

    group('Contrast', () {
      test('constructor', () {
        expect(Contrast, isNotNull, reason: 'Contrast filter should exist');
        final filter = Contrast();
        expect(filter, isA<Contrast>(), reason: 'should inherit from Contrast');
      });

      test('properties', () {
        final filter = Contrast();
        expect(filter.type, 'Contrast', reason: 'type should be Contrast');
        expect(filter.contrast, 0, reason: 'default contrast should be 0');
        final filter2 = Contrast({'contrast': 0.12});
        expect(filter2.contrast, 0.12,
            reason: 'contrast should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Contrast();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values', () {
        final filter = Contrast({'contrast': 0.2});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(options, [236, 86, 11, 1, 0, 255, 0, 1, 255, 255, 0, 1]);
      });

      test('toObject', () {
        final filter = Contrast();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Contrast","contrast":0}');
        filter.contrast = 100;
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Contrast","contrast":100}');
      });

      test('toJSON', () {
        final filter = Contrast();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Contrast","contrast":0}');
        filter.contrast = 100;
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Contrast","contrast":100}');
      });

      test('fromObject', () async {
        final filter = Contrast();
        final object = filter.toObject();
        final restoredFilter = await Contrast.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Contrast();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when contrast is 0');
        filter.contrast = 0.6;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when contrast changes');
      });
    });

    group('Saturation', () {
      test('constructor', () {
        expect(Saturation, isNotNull, reason: 'Saturation filter should exist');
        final filter = Saturation();
        expect(filter, isA<Saturation>(),
            reason: 'should inherit from Saturation');
      });

      test('properties', () {
        final filter = Saturation();
        expect(filter.type, 'Saturation', reason: 'type should be Saturation');
        expect(filter.saturation, 0, reason: 'default saturation should be 0');
        final filter2 = Saturation({'saturation': 0.12});
        expect(filter2.saturation, 0.12,
            reason: 'saturation should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Saturation();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values Saturation', () {
        final filter = Saturation({'saturation': 0.2});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(options, [200, 80, 20, 1, 0, 255, 0, 1, 255, 255, 0, 1]);
      });

      test('toObject', () {
        final filter = Saturation();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Saturation","saturation":0}');
        filter.saturation = 100;
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Saturation","saturation":100}');
      });

      test('toJSON', () {
        final filter = Saturation();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Saturation","saturation":0}');
        filter.saturation = 100;
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Saturation","saturation":100}');
      });

      test('fromObject', () async {
        final filter = Saturation();
        final object = filter.toObject();
        final restoredFilter = await Saturation.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Saturation();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when saturation is 0');
        filter.saturation = 0.6;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when saturation changes');
      });
    });

    group('Gamma', () {
      test('constructor', () {
        expect(Gamma, isNotNull, reason: 'Gamma filter should exist');
        final filter = Gamma();
        expect(filter, isA<Gamma>(), reason: 'should inherit from Gamma');
      });

      test('properties', () {
        final filter = Gamma();
        expect(filter.type, 'Gamma', reason: 'type should be Gamma');
        expect(filter.gamma, [1, 1, 1],
            reason: 'default gamma should match expected values');
        final filter2 = Gamma({
          'gamma': [0.1, 0.5, 1.3]
        });
        expect(filter2.gamma, [0.1, 0.5, 1.3],
            reason: 'gamma should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Gamma();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values', () {
        final filter = Gamma({
          'gamma': [0.1, 0.5, 1.3]
        });
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(options, [22, 39, 72, 1, 0, 255, 21, 1, 255, 255, 8, 1]);
      });

      test('toObject', () {
        final filter = Gamma();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Gamma","gamma":[1,1,1]}');
        filter.gamma = [0.1, 0.5, 1.3];
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Gamma","gamma":[0.1,0.5,1.3]}');
      });

      test('toJSON', () {
        final filter = Gamma();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Gamma","gamma":[1,1,1]}');
        filter.gamma = [1.5, 1.5, 1.5];
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Gamma","gamma":[1.5,1.5,1.5]}');
      });

      test('fromObject', () async {
        final filter = Gamma();
        final object = filter.toObject();
        final restoredFilter = await Gamma.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Gamma();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when gamma is [1,1,1]');
        filter.gamma = [1.5, 1.5, 1.5];
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when gamma changes');
      });
    });

    group('Convolute', () {
      test('constructor', () {
        expect(Convolute, isNotNull, reason: 'Convolute filter should exist');
        final filter = Convolute();
        expect(filter, isA<Convolute>(),
            reason: 'should inherit from Convolute');
      });

      test('properties', () {
        final filter = Convolute();
        expect(filter.type, 'Convolute', reason: 'type should be Convolute');
        expect(filter.opaque, false, reason: 'default opaque should be false');
        expect(filter.matrix, [0, 0, 0, 0, 1, 0, 0, 0, 0],
            reason: 'default matrix should match expected values');
        final filter2 = Convolute({
          'opaque': 0.5,
          'matrix': [1, -1, 1, 0, 1, 0, 0, 0, 0],
        });
        // PORT NOTE: `opaque` is a `bool` in Dart; the TS spec passes `0.5`
        // (ts-expect-error) and the filter only ever reads it as truthy, so
        // the Dart field keeps the JS truthiness of the value.
        expect(filter2.opaque, isTrue,
            reason: 'opaque should match constructor value');
        expect(filter2.matrix, [1, -1, 1, 0, 1, 0, 0, 0, 0],
            reason: 'matrix should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Convolute();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d keeps alpha when the filter is opaque', () {
        final filter = Convolute({'opaque': true});
        final imageData = context.createImageData(1.toJS, 1);
        imageData.data.toDart.setAll(0, [10, 20, 30, 40]);
        final options = _state(imageData);
        filter.applyTo2d(options);
        expect(_data(options.imageData), [10, 20, 30, 40]);
      });

      test('applyTo2d convolves alpha when the filter is not opaque', () {
        final filter = Convolute({
          'matrix': [0, 0, 0, 0, 1, 0.5, 0, 0, 0],
        });
        final imageData = context.createImageData(2.toJS, 1);
        imageData.data.toDart.setAll(0, [10, 20, 30, 40, 50, 60, 70, 80]);
        final options = _state(imageData);
        filter.applyTo2d(options);
        expect(_data(options.imageData), [35, 50, 65, 80, 50, 60, 70, 80]);
      });

      test('toObject', () {
        final filter = Convolute({'opaque': true});
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"Convolute","opaque":true,"matrix":[0,0,0,0,1,0,0,0,0]}');
      });

      test('toJSON', () {
        final filter = Convolute({'opaque': true});
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json),
            '{"type":"Convolute","opaque":true,"matrix":[0,0,0,0,1,0,0,0,0]}');
      });

      test('fromObject', () async {
        final filter = Convolute();
        final object = filter.toObject();
        final restoredFilter = await Convolute.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Convolute();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should never be neutral');
      });
    });

    group('Grayscale', () {
      test('constructor', () {
        expect(Grayscale, isNotNull, reason: 'Grayscale filter should exist');
        final filter = Grayscale();
        expect(filter, isA<Grayscale>(),
            reason: 'should inherit from Grayscale');
      });

      test('properties', () {
        final filter = Grayscale();
        expect(filter.type, 'Grayscale', reason: 'type should be Grayscale');
      });

      test('applyTo2d', () {
        final filter = Grayscale();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values Grayscale average', () {
        final filter = Grayscale({'mode': 'average'});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [117, 117, 117, 1, 98, 98, 98, 1, 171, 171, 171, 1]);
      });

      test('applyTo2d values Grayscale lightness', () {
        final filter = Grayscale({'mode': 'lightness'});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [125, 125, 125, 1, 132, 132, 132, 1, 129, 129, 129, 1]);
      });

      test('applyTo2d values Grayscale luminosity', () {
        final filter = Grayscale({'mode': 'luminosity'});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [118, 118, 118, 1, 191, 191, 191, 1, 237, 237, 237, 1]);
      });

      test('toObject', () {
        final filter = Grayscale({'mode': 'lightness'});
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Grayscale","mode":"lightness"}');
      });

      test('toJSON', () {
        final filter = Grayscale();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Grayscale","mode":"average"}');
      });

      test('fromObject', () async {
        final filter = Grayscale();
        final object = filter.toObject();
        final restoredFilter = await Grayscale.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Grayscale();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should never be neutral');
      });
    });

    group('Invert', () {
      test('constructor', () {
        expect(Invert, isNotNull, reason: 'Invert filter should exist');
        final filter = Invert();
        expect(filter, isA<Invert>(), reason: 'should inherit from Invert');
      });

      test('properties', () {
        final filter = Invert();
        expect(filter.type, 'Invert', reason: 'type should be Invert');
      });

      test('applyTo2d', () {
        final filter = Invert();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values Invert', () {
        final filter = Invert();
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(options, [55, 155, 205, 1, 225, 0, 245, 1, 0, 0, 252, 1]);
      });

      test('toObject', () {
        final filter = Invert();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"Invert","alpha":false,"invert":true}');
      });

      test('toJSON', () {
        final filter = Invert({'alpha': true});
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(
            jsonEncode(json), '{"type":"Invert","alpha":true,"invert":true}');
      });

      test('fromObject', () async {
        final filter = Invert();
        final object = filter.toObject();
        final restoredFilter = await Invert.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Invert();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when default');
        filter.invert = false;
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when invert is false');
      });
    });

    group('Noise', () {
      test('constructor', () {
        expect(Noise, isNotNull, reason: 'Noise filter should exist');
        final filter = Noise();
        expect(filter, isA<Noise>(), reason: 'should inherit from Noise');
      });

      test('properties', () {
        final filter = Noise();
        expect(filter.type, 'Noise', reason: 'type should be Noise');
        expect(filter.noise, 0, reason: 'default noise should be 0');
        final filter2 = Noise({'noise': 200});
        expect(filter2.noise, 200,
            reason: 'noise should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Noise();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('toObject', () {
        final filter = Noise();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Noise","noise":0}');
        filter.noise = 100;
        object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Noise","noise":100}');
      });

      test('toJSON', () {
        final filter = Noise();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        var json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Noise","noise":0}');
        filter.noise = 100;
        json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Noise","noise":100}');
      });

      test('fromObject', () async {
        final filter = Noise();
        final object = filter.toObject();
        final restoredFilter = await Noise.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Noise();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when noise is 0');
        filter.noise = 1;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when noise changes');
      });
    });

    group('Pixelate', () {
      test('constructor', () {
        expect(Pixelate, isNotNull, reason: 'Pixelate filter should exist');
        final filter = Pixelate();
        expect(filter, isA<Pixelate>(), reason: 'should inherit from Pixelate');
      });

      test('properties', () {
        final filter = Pixelate();
        expect(filter.type, 'Pixelate', reason: 'type should be Pixelate');
        expect(filter.blocksize, 4, reason: 'default blocksize should be 4');
        final filter2 = Pixelate({'blocksize': 8});
        expect(filter2.blocksize, 8,
            reason: 'blocksize should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Pixelate();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d values Pixelate', () {
        final filter = Pixelate({'blocksize': 2});
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(
            options, [200, 100, 50, 1, 200, 100, 50, 1, 255, 255, 3, 1]);
      });

      test('toObject', () {
        final filter = Pixelate();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Pixelate","blocksize":4}');
      });

      test('toJSON', () {
        final filter = Pixelate();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Pixelate","blocksize":4}');
      });

      test('fromObject', () async {
        final filter = Pixelate();
        final object = filter.toObject();
        final restoredFilter = await Pixelate.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Pixelate();
        filter.blocksize = 1;
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when blockSize is 1');
        filter.blocksize = 4;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when blockSize changes');
      });
    });

    group('RemoveColor', () {
      test('constructor', () {
        expect(RemoveColor, isNotNull,
            reason: 'RemoveColor filter should exist');
        final filter = RemoveColor();
        expect(filter, isA<RemoveColor>(),
            reason: 'should inherit from RemoveColor');
      });

      test('properties', () {
        final filter = RemoveColor();
        expect(filter.type, 'RemoveColor',
            reason: 'type should be RemoveColor');
        expect(filter.distance, 0.02,
            reason: 'default distance should be 0.02');
        expect(filter.color, '#FFFFFF',
            reason: 'default color should be #FFFFFF');
        final filter2 = RemoveColor({'distance': 0.6, 'color': '#FF0000'});
        expect(filter2.distance, 0.6,
            reason: 'distance should match constructor value');
        expect(filter2.color, '#FF0000',
            reason: 'color should match constructor value');
      });

      test('applyTo2d', () {
        final filter = RemoveColor();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('applyTo2d with color', () {
        final filter = RemoveColor({'color': '#C86432'});
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
        final options = _state(_createImageData(context));
        filter.applyTo2d(options);
        _expectData(options, [200, 100, 50, 0, 30, 255, 10, 1, 255, 255, 3, 1]);
      });

      test('toObject', () {
        final filter = RemoveColor();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"RemoveColor","color":"#FFFFFF","distance":0.02,"useAlpha":false}');
      });

      test('toJSON', () {
        final filter = RemoveColor({'color': 'blue', 'useAlpha': true});
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json),
            '{"type":"RemoveColor","color":"blue","distance":0.02,"useAlpha":true}');
      });

      test('fromObject', () async {
        final filter = RemoveColor();
        final object = filter.toObject();
        final restoredFilter = await RemoveColor.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = RemoveColor();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should never be neutral');
      });
    });

    group('Sepia', () {
      test('constructor', () {
        expect(Sepia, isNotNull, reason: 'Sepia filter should exist');
        final filter = Sepia();
        expect(filter, isA<Sepia>(), reason: 'should inherit from Sepia');
        expect(filter, isA<ColorMatrix>(),
            reason: 'should inherit from ColorMatrix');
      });

      test('properties', () {
        final filter = Sepia();
        expect(filter.type, 'Sepia', reason: 'type should be Sepia');
      });

      test('applyTo2d', () {
        final filter = Sepia();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('toObject', () {
        final filter = Sepia();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Sepia","colorsOnly":false}');
      });

      test('toJSON', () {
        final filter = Sepia();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Sepia","colorsOnly":false}');
      });

      test('fromObject', () async {
        final filter = Sepia();
        final object = filter.toObject();
        final restoredFilter = await Sepia.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Sepia();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should never be neutral');
      });
    });

    group('Resize', () {
      test('constructor', () {
        expect(Resize, isNotNull, reason: 'Resize filter should exist');
        final filter = Resize();
        expect(filter, isA<Resize>(), reason: 'should inherit from Resize');
      });

      test('properties', () {
        final filter = Resize();
        expect(filter.type, 'Resize', reason: 'type should be Resize');
        expect(filter.resizeType, 'hermite',
            reason: 'default resizeType should be hermite');
        expect(filter.lanczosLobes, 3,
            reason: 'default lanczosLobes should be 3');
        expect(filter.scaleX, 1, reason: 'default scaleX should be 1');
        expect(filter.scaleY, 1, reason: 'default scaleY should be 1');
        final filter2 = Resize({
          'resizeType': 'bilinear',
          'scaleX': 0.3,
          'scaleY': 0.3,
        });
        expect(filter2.resizeType, 'bilinear',
            reason: 'resizeType should match constructor value');
        expect(filter2.scaleX, 0.3,
            reason: 'scaleX should match constructor value');
        expect(filter2.scaleY, 0.3,
            reason: 'scaleY should match constructor value');
      });

      test('applyTo2d', () {
        final filter = Resize();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('toObject', () {
        final filter = Resize();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        var object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"Resize","resizeType":"hermite","scaleX":1,"scaleY":1,"lanczosLobes":3}');
        filter.resizeType = 'bilinear';
        object = filter.toObject();
        expect(jsonEncode(object),
            '{"type":"Resize","resizeType":"bilinear","scaleX":1,"scaleY":1,"lanczosLobes":3}');
      });

      test('fromObject', () async {
        final filter = Resize();
        final object = filter.toObject();
        final restoredFilter = await Resize.fromObject(object);
        expect(restoredFilter, isA<Resize>(),
            reason: 'should inherit from Resize');
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
        filter.resizeType = 'bilinear';
        filter.scaleX = 0.8;
        filter.scaleY = 0.8;
        final object2 = filter.toObject();
        final restoredFilter2 = await Resize.fromObject(object2);
        _expectSameFilter(restoredFilter2, filter,
            'restored filter with custom values should match original');
      });

      test('isNeutralState', () {
        final filter = Resize();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when scale is 1');
        filter.scaleX = 1.4;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when scale changes');
      });
    });

    group('Blur', () {
      test('isNeutralState', () {
        final filter = Blur();
        expect(filter.isNeutralState(), isTrue,
            reason: 'should be neutral when blur is 0');
        filter.blur = 0.3;
        expect(filter.isNeutralState(), isFalse,
            reason: 'should not be neutral when blur changes');
      });
    });

    group('Vibrance', () {
      test('constructor', () {
        expect(Vibrance, isNotNull, reason: 'Vibrance filter should exist');
        final filter = Vibrance({'vibrance': 0.6});
        expect(filter, isA<Vibrance>(), reason: 'should inherit from Vibrance');
        expect(filter.vibrance, 0.6,
            reason: 'parameters should be initialized');
        expect(filter.type, 'Vibrance', reason: 'type should be Vibrance');
      });

      test('applyTo2d', () {
        final filter = Vibrance();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test(
          'applyTo2d adjusts muted color channels and keeps the dominant channel',
          () {
        final filter = Vibrance({'vibrance': 1});
        final imageData = context.createImageData(3.toJS, 1);
        imageData.data.toDart
            .setAll(0, [200, 100, 50, 255, 30, 255, 10, 255, 10, 20, 30, 255]);
        filter.applyTo2d(_state(imageData));
        expect(_data(imageData),
            [200, 35, 0, 255, 0, 255, 0, 255, 8, 19, 30, 255]);
      });

      test('toObject', () {
        final filter = Vibrance();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        expect(jsonEncode(object), '{"type":"Vibrance","vibrance":0}');
      });

      test('toJSON', () {
        final filter = Vibrance();
        expect(filter.toJSON, isA<Function>(),
            reason: 'should have toJSON method');
        final json = filter.toJSON();
        expect(jsonEncode(json), '{"type":"Vibrance","vibrance":0}');
      });

      test('fromObject', () async {
        final filter = Vibrance({'vibrance': 0.3});
        final object = filter.toObject();
        final restoredFilter = await Vibrance.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = Vibrance();
        filter.vibrance = 0;
        expect(filter.isNeutralState(), isTrue,
            reason: '0 vibrance should be neutral');
        filter.vibrance = 0.5;
        expect(filter.isNeutralState(), isFalse,
            reason: '0.5 vibrance should not be neutral');
      });
    });

    group('BlendColor', () {
      test('constructor', () {
        expect(BlendColor, isNotNull, reason: 'BlendColor filter should exist');
        final filter = BlendColor({'color': 'red'});
        expect(filter, isA<BlendColor>(),
            reason: 'should inherit from BlendColor');
        expect(filter.color, 'red', reason: 'parameters should be initialized');
        expect(filter.type, 'BlendColor', reason: 'type should be BlendColor');
      });

      test('applyTo2d', () {
        final filter = BlendColor();
        expect(filter.applyTo2d, isA<Function>(),
            reason: 'should have applyTo2d method');
      });

      test('toObject', () {
        final filter = BlendColor();
        expect(filter.toObject, isA<Function>(),
            reason: 'should have toObject method');
        final object = filter.toObject();
        final expected = {
          'type': 'BlendColor',
          'color': '#F95C63',
          'alpha': 1,
          'mode': 'multiply',
        };
        expect(object, expected,
            reason: 'serialized object should match expected value');
        final json = filter.toJSON();
        expect(json, expected,
            reason: 'JSON representation should match expected value');
      });

      test('fromObject', () async {
        final filter = BlendColor({'color': 'blue', 'alpha': 0.5});
        final object = filter.toObject();
        final restoredFilter = await BlendColor.fromObject(object);
        _expectSameFilter(
            restoredFilter, filter, 'restored filter should match original');
      });

      test('isNeutralState', () {
        final filter = BlendColor();
        expect(filter.isNeutralState(), isFalse,
            reason: 'should never be neutral');
      });
    });
  });

  // Extra coverage kept from the port phase (not part of the TS spec).
  group('port extras', () {
    web.ImageData imageData(int w, int h, List<int> values) {
      final imageData = context.createImageData(w.toJS, h);
      imageData.data.toDart.setAll(0, values);
      return imageData;
    }

    test('Convolute getCacheKey', () {
      expect(Convolute().getCacheKey(), 'Convolute_3_0');
      expect(Convolute({'opaque': true}).getCacheKey(), 'Convolute_3_1');
    });

    test('Sepia defaults matrix', () {
      final filter = Sepia();
      expect(filter.colorsOnly, isFalse);
      expect(filter.matrix, Sepia.defaults['matrix']);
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

    for (final type in ['hermite', 'bilinear', 'lanczos', 'sliceHack']) {
      test('Resize applyTo2d $type halves the image', () {
        final values = <int>[];
        for (var i = 0; i < 16; i++) {
          values.addAll([200, 100, 50, 255]);
        }
        final options = _state(imageData(4, 4, values));
        Resize({'resizeType': type, 'scaleX': 0.5, 'scaleY': 0.5})
            .applyTo2d(options);
        expect(options.imageData.width, 2);
        expect(options.imageData.height, 2);
        final data = _data(options.imageData);
        expect(data.length, 16);
        expect(data.sublist(0, 4), [200, 100, 50, 255]);
      });
    }

    test('Blur applyTo2d keeps a uniform image unchanged', () {
      final values = <int>[];
      for (var i = 0; i < 9; i++) {
        values.addAll([10, 20, 30, 255]);
      }
      final options = _state(imageData(3, 3, values));
      Blur({'blur': 0.5}).applyTo2d(options);
      expect(_data(options.imageData).sublist(0, 4), [10, 20, 30, 255]);
    });

    test('BlendColor applyTo2d multiply', () {
      final filter = BlendColor({'color': '#808080', 'mode': 'multiply'});
      final options = _state(imageData(1, 1, [200, 100, 50, 255]));
      filter.applyTo2d(options);
      expect(_data(options.imageData), [100, 50, 25, 255]);
    });

    test('Canvas2dFilterBackend applyFilters draws on the target canvas', () {
      final source =
          web.document.createElement('canvas') as web.HTMLCanvasElement
            ..width = 2
            ..height = 1;
      final sctx = source.getContext('2d')! as web.CanvasRenderingContext2D;
      sctx.putImageData(
          imageData(2, 1, [200, 100, 50, 255, 30, 255, 10, 255]), 0, 0);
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
