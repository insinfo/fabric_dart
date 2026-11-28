// Port of fabric.js `src/util/misc/objectEnlive.spec.ts`.
@TestOn('browser')
library;

import 'dart:async';

import 'package:fabric_dart/src/class_registry.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/image.dart';
import 'package:fabric_dart/src/shapes/rect.dart';
import 'package:fabric_dart/src/util/internals/console.dart';
import 'package:fabric_dart/src/util/misc/object_enlive.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

class Test {
  Test(this.opts);
  final Object? opts;

  static Future<dynamic> fromObject(Map<String, dynamic> opts,
          [Map<String, dynamic>? options]) async =>
      Test(opts);
}

void main() {
  group('enlivenObjects reviver', () {
    // TS `afterEach(() => vi.restoreAllMocks())`: restores the registry entry
    // replaced by the `vi.spyOn(Rect, 'fromObject')` port below.
    FabricClassEntry? savedRect;
    tearDown(() {
      if (savedRect != null) {
        classRegistry.setClass(savedRect!, 'Rect');
        savedRect = null;
      }
    });

    test('does not infer the loaded object type from a reviver fallback',
        () async {
      final fallback = Shadow();
      final objects = await enlivenObjects<Object?>([
        {'type': 'Rect'}
      ], {
        'reviver': (Object? serialized, Object? instance, [Object? error]) =>
            fallback,
      });

      // `expectTypeOf` (compile-time TS check) has no runtime counterpart.
      expect(objects, hasLength(1));
      expect(objects[0], isA<Rect>());
      expect(identical(objects[0], fallback), isFalse);
    });

    test('uses a synchronous fallback when an object cannot be enlivened',
        () async {
      final error = FabricError('Cannot enliven object');
      // TS `vi.spyOn(Rect, 'fromObject').mockRejectedValueOnce(error)`.
      savedRect = classRegistry.getClass('Rect');
      var rejected = false;
      classRegistry.setClass(
          FabricClassEntry(
            type: 'Rect',
            fromObject: (object, [options]) {
              if (!rejected) {
                rejected = true;
                return Future<dynamic>.error(error);
              }
              return Rect.fromObject(object, options);
            },
          ),
          'Rect');
      final serialized = <String, dynamic>{'type': 'Rect'};
      final fallback = Rect({'width': 42});
      final objects = await enlivenObjects<Rect>([
        serialized
      ], {
        'reviver': (Object? serializedObject, Rect? instance,
            [Object? reviverError]) {
          expect(identical(serializedObject, serialized), isTrue);
          expect(instance, isNull);
          expect(identical(reviverError, error), isTrue);
          return fallback;
        },
      });

      expect(objects, hasLength(1));
      expect(identical(objects[0], fallback), isTrue);
    });

    test(
        'accepts an async reviver that modifies the instance without returning it',
        () async {
      final objects = await enlivenObjects<Rect>([
        {'type': 'Rect'}
      ], {
        'reviver': (Object? serializedObject, Rect? instance,
            [Object? error]) async {
          await Future<void>.value();
          instance?.set({'width': 42});
        },
      });

      expect(objects, hasLength(1));
      expect(objects[0], isA<Rect>());
      expect(objects[0].width, 42);
    });
  });

  final mockedRectWithCustomProperty = <String, dynamic>{
    'type': 'rect',
    'width': 100,
    // will become a shadow
    'shadow': {
      'type': 'shadow',
      'blur': 5,
    },
    // will become a rect
    'custom1': {
      'type': 'rect',
      'width': 50,
    },
    'custom2': {
      'type': 'nothing',
      'value': 3,
    },
    // will become a set
    'custom3': {
      'type': 'registered',
    },
  };

  // PORT NOTE: the TS suite is `describe.skip` only because image loading
  // does not work in jsdom ("this test needs to be run in real browser");
  // the Dart tests run in Chrome, so the suite is active here.
  group('enlivenObjects', () {
    test('will enlive correctly', () async {
      final [rect] = await enlivenObjects<Rect>([mockedRectWithCustomProperty]);
      expect(rect, isA<Rect>());
      expect(rect.shadow, isA<Shadow>());
      expect(rect.get('custom1'), isA<Rect>());
      expect(rect.get('custom2'), {
        'type': 'nothing',
        'value': 3,
      });
      expect(rect.hasProperty('custom3'), isTrue);
      expect(rect.get('custom3'), {
        'type': 'registered',
      });
    });

    test('will enlive correctly newly registered props', () async {
      classRegistry.setClass(
          const FabricClassEntry(
              type: 'registered', fromObject: Test.fromObject),
          'registered');
      final [rect] = await enlivenObjects<Rect>([mockedRectWithCustomProperty]);
      expect(rect, isA<Rect>());
      expect(rect.shadow, isA<Shadow>());
      expect(rect.get('custom1'), isA<Rect>());

      expect(rect.hasProperty('custom2'), isTrue);
      expect(rect.get('custom2'), {
        'type': 'nothing',
        'value': 3,
      });
      expect(rect.get('custom3'), isA<Test>());
    });

    group('loadImage', () {
      String basename(String path) =>
          path.substring((path.lastIndexOf('\\') > path.lastIndexOf('/')
                  ? path.lastIndexOf('\\')
                  : path.lastIndexOf('/')) +
              1);

      // TS: '../../../../../test/fixtures/very_large_image.jpg' (relative to
      // the spec source); `dart test` serves `test/`.
      final IMG_URL =
          Uri.base.resolve('../../fixtures/very_large_image.jpg').toString();
      const IMG_URL_NON_EXISTING = 'http://www.google.com/non-existing';

      test('loads images correctly', () async {
        final obj = await loadImage(IMG_URL);
        final oImg = FabricImage(obj);
        expect(
            RegExp(r'fixtures/very_large_image\.jpg$').hasMatch(oImg.getSrc()),
            isTrue);
      });

      test('handles empty image URLs', () async {
        final img = await loadImage('');
        expect(img, isA<web.HTMLImageElement>());
        expect(img.src, '');
      });

      test('handles crossOrigin parameter correctly', () async {
        final img = await loadImage(IMG_URL, {'crossOrigin': 'anonymous'});
        expect(basename(img.src), basename(IMG_URL));
        expect(img.crossOrigin, 'anonymous');
      });

      test('handles non-existing image URLs with proper error', () async {
        await expectLater(
            loadImage(IMG_URL_NON_EXISTING), throwsA(isA<FabricError>()));
      });

      test('respects AbortController signals', () async {
        final abortController = web.AbortController();
        final promise = loadImage(IMG_URL, {'signal': abortController.signal});
        abortController.abort();
        await expectLater(promise,
            throwsA(isA<web.Event>().having((e) => e.type, 'type', 'abort')));
      });
    });
  });
}
