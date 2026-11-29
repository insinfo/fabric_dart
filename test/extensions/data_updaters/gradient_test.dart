// Port of fabric.js `packages/data-updaters/src/gradient/index.spec.ts`.
//
// Snapshots (`__snapshots__/index.spec.ts.snap`) are inlined as literals.
@TestOn('browser')
library;

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/src/extensions/data_updaters/gradient/index.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

final Map<String, dynamic> oldGradientOptions = {
  'type': 'linear',
  'colorStops': [
    {
      'color': 'red',
      'offset': 1,
      'opacity': 0.5,
    },
    {
      'color': 'rgba(0,0,255,0.5)',
      'offset': 0.5,
    },
    {
      'color': 'rgba(0,255,0,0.5)',
      'offset': 0,
      'opacity': 0.3,
    },
  ],
};

final Map<String, dynamic> oldSerializedGradient = {
  'type': 'linear',
  'colorStops': [
    {
      'color': 'red',
      'offset': 1,
      'opacity': 0.5,
    },
    {
      'color': 'rgba(0,0,255,0.5)',
      'offset': 0.5,
    },
    {
      'color': 'rgba(0,255,0,0.5)',
      'offset': 0,
      'opacity': 0.3,
    },
  ],
};

/// TS `vitest.fn()`: records every call (never reset, like in the spec).
final List<List<Object?>> addColorStopMockCalls = [];

/// TS `expect(addColorStopMock).toHaveBeenCalledWith(offset, color)`.
Matcher hasBeenCalledWith(num offset, String color) => anyElement(
      predicate<List<Object?>>(
        (call) => call.length == 2 && call[0] == offset && call[1] == color,
        'call ($offset, $color)',
      ),
    );

/// TS `{ createLinearGradient: () => ({ addColorStop: addColorStopMock }) }`.
final web.CanvasRenderingContext2D ctxMock = () {
  final ctx = JSObject();
  ctx['createLinearGradient'] = (JSAny? x1, JSAny? y1, JSAny? x2, JSAny? y2) {
    final gradient = JSObject();
    gradient['addColorStop'] = (JSAny? offset, JSAny? color) {
      addColorStopMockCalls.add([offset.dartify(), color.dartify()]);
    }.toJS;
    return gradient;
  }.toJS;
  return ctx as web.CanvasRenderingContext2D;
}();

List<Map<String, dynamic>> _colorStops(Gradient gradient) =>
    gradient.colorStops.map((colorStop) => colorStop.toMap()).toList();

/// Snapshot of the old color stops (opacity preserved, not merged).
const List<Map<String, dynamic>> _oldColorStopsSnapshot = [
  {
    'color': 'red',
    'offset': 1,
    'opacity': 0.5,
  },
  {
    'color': 'rgba(0,0,255,0.5)',
    'offset': 0.5,
  },
  {
    'color': 'rgba(0,255,0,0.5)',
    'offset': 0,
    'opacity': 0.3,
  },
];

List<Map<String, dynamic>> get _oldColorStops =>
    (oldGradientOptions['colorStops'] as List).cast<Map<String, dynamic>>();

void main() {
  group('installGradientUpdater', () {
    group('Without using it opacity information is lost', () {
      test('Init gradient from options preserve old color stops', () {
        final gradient = Gradient(oldGradientOptions);
        expect(_colorStops(gradient), _oldColorStopsSnapshot);
      });
      test('old color stops do not render the old opacity', () {
        final gradient = Gradient(oldGradientOptions);
        gradient.toLive(ctxMock);
        for (final colorStop in _oldColorStops) {
          expect(
            addColorStopMockCalls,
            hasBeenCalledWith(
                colorStop['offset'] as num, colorStop['color'] as String),
          );
        }
      });
      test('FromObject will preserve the old color stop', () async {
        final gradient = await Gradient.fromObject(oldSerializedGradient);
        expect(_colorStops(gradient), _oldColorStopsSnapshot);
      });
      test('FromObject will preserve the but wont render the old opacity',
          () async {
        final gradient = await Gradient.fromObject(oldSerializedGradient);
        gradient.toLive(ctxMock);
        for (final colorStop in _oldColorStops) {
          expect(
            addColorStopMockCalls,
            hasBeenCalledWith(
                colorStop['offset'] as num, colorStop['color'] as String),
          );
        }
      });
    });
    group('After intalling the wrapper', () {
      setUpAll(() {
        installGradientUpdater();
      });
      test('Init gradient from options still preserve old color stops', () {
        final gradient = Gradient(oldGradientOptions);
        expect(_colorStops(gradient), _oldColorStopsSnapshot);
      });
      test('old color stops do not render the old opacity', () {
        final gradient = Gradient(oldGradientOptions);
        gradient.toLive(ctxMock);
        for (final colorStop in _oldColorStops) {
          expect(
            addColorStopMockCalls,
            hasBeenCalledWith(
                colorStop['offset'] as num, colorStop['color'] as String),
          );
        }
      });
      test('FromObject will merge the old opacity into color', () async {
        final gradient = await Gradient.fromObject(oldSerializedGradient);
        expect(_colorStops(gradient), [
          {
            'color': 'rgba(255,0,0,0.5)',
            'offset': 1,
          },
          {
            'color': 'rgba(0,0,255,0.5)',
            'offset': 0.5,
          },
          {
            'color': 'rgba(0,255,0,0.3)',
            'offset': 0,
          },
        ]);
      });
      test('FromObject will render with the new colors', () async {
        final gradient = await Gradient.fromObject(oldSerializedGradient);
        gradient.toLive(ctxMock);
        final oldColorStops = _oldColorStops;
        for (var index = 0; index < oldColorStops.length; index++) {
          expect(
            addColorStopMockCalls,
            hasBeenCalledWith(oldColorStops[index]['offset'] as num,
                gradient.colorStops[index].color),
          );
        }
      });
    });
  });
}
