@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:fabric_dart/font_face_observer.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final String _fontUrl =
    Uri.base.resolve('../fixtures/Ubuntu-Regular.ttf').toString();

/// Registers [family] (Ubuntu-Regular.ttf) in `document.fonts` without
/// loading it: FontFaceObserver must trigger / wait for the load.
void _addFontFace(String family) {
  final face = web.FontFace(family, 'url($_fontUrl)'.toJS);
  web.document.fonts.add(face);
}

void main() {
  tearDown(() {
    FontFaceObserver.SUPPORTS_NATIVE_FONT_LOADING = null;
  });

  group('constructor', () {
    test('descriptors default to normal', () {
      final observer = FontFaceObserver('my family');
      expect(observer.family, 'my family');
      expect(observer.style, 'normal');
      expect(observer.weight, 'normal');
      expect(observer.stretch, 'normal');
      expect(observer.context, web.window);
    });

    test('uses the given descriptors (weight as number or string)', () {
      final a = FontFaceObserver(
          'a',
          const FontFaceObserverDescriptors(
              style: 'italic', weight: 700, stretch: 'condensed'));
      expect(a.style, 'italic');
      expect(a.weight, '700');
      expect(a.stretch, 'condensed');
      final b = FontFaceObserver(
          'b', const FontFaceObserverDescriptors(weight: 'bold'));
      expect(b.weight, 'bold');
      expect(b.style, 'normal');
    });

    test('getStyle builds the font shorthand', () {
      final observer = FontFaceObserver('my family',
          const FontFaceObserverDescriptors(style: 'italic', weight: 'bold'));
      final stretch = FontFaceObserver.supportsStretch() ? 'normal' : '';
      expect(observer.getStyle('"my family"'),
          'italic bold $stretch 100px "my family"');
    });
  });

  group('native font loading (document.fonts)', () {
    test('Chrome supports native font loading without the Safari 10 bug', () {
      expect(FontFaceObserver.supportsNativeFontLoading(web.window), isTrue);
      expect(FontFaceObserver.hasSafari10Bug(web.window), isFalse);
    });

    test('resolves with the observer once the FontFace is loaded', () async {
      _addFontFace('FFO Native Ubuntu');
      final observer = FontFaceObserver('FFO Native Ubuntu');
      final result = await observer.load(null, 10000);
      expect(result, same(observer));
      expect(web.document.fonts.check('16px "FFO Native Ubuntu"'), isTrue);
    });

    test('resolves for a custom test string', () async {
      _addFontFace('FFO Native Ubuntu Text');
      await FontFaceObserver('FFO Native Ubuntu Text').load('ÁÉÍ abc', 10000);
    });

    test('rejects with a timeout for a font that does not exist', () async {
      final sw = Stopwatch()..start();
      await expectLater(
          FontFaceObserver('FFO Missing Font').load(null, 300),
          throwsA(isA<TimeoutException>()
              .having((e) => e.message, 'message', '300ms timeout exceeded')));
      expect(sw.elapsedMilliseconds, greaterThanOrEqualTo(250));
    });
  });

  group('fallback detection (scroll based)', () {
    setUp(() {
      FontFaceObserver.SUPPORTS_NATIVE_FONT_LOADING = false;
    });

    test('resolves once the font is applied and changes the widths', () async {
      _addFontFace('FFO Fallback Ubuntu');
      final childrenBefore = web.document.body!.childElementCount;
      final observer = FontFaceObserver('FFO Fallback Ubuntu');
      final result = await observer.load(null, 10000);
      expect(result, same(observer));
      // the measuring container is removed
      expect(web.document.body!.childElementCount, childrenBefore);
    });

    test('rejects with a timeout and removes the container', () async {
      final childrenBefore = web.document.body!.childElementCount;
      await expectLater(
          FontFaceObserver('FFO Fallback Missing').load(null, 300),
          throwsA(isA<TimeoutException>()
              .having((e) => e.message, 'message', '300ms timeout exceeded')));
      expect(web.document.body!.childElementCount, childrenBefore);
    });
  });
}
