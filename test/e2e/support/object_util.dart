// VM side: port of packages/e2e/utils/ObjectUtil.ts and TextUtil.ts.
@TestOn('vm')
library;

import 'dart:math' as math;

import 'package:test/test.dart';

import 'page.dart';

/// TS `oCoords[controlName]` (`TOCoord`: a point plus its corners).
class ControlPoint extends math.Point<double> {
  ControlPoint(super.x, super.y, {required this.corner, this.touchCorner});

  factory ControlPoint.fromJson(Map json) {
    Map<String, math.Point<double>>? corners(Object? value) => value == null
        ? null
        : {
            for (final e in (value as Map).entries)
              e.key as String: pointFromJson(e.value)
          };
    return ControlPoint(
      (json['x'] as num).toDouble(),
      (json['y'] as num).toDouble(),
      corner: corners(json['corner']) ?? const {},
      touchCorner: corners(json['touchCorner']),
    );
  }

  final Map<String, math.Point<double>> corner;
  final Map<String, math.Point<double>>? touchCorner;
}

class ObjectUtil {
  ObjectUtil(
    this.page,

    /// the key matching the a key returned from the `beforeAll` or `before`
    /// callback of the test's `app.dart`
    this.objectId,
  );

  final E2EPage page;
  final String objectId;

  /// TS `executeInBrowser((object, context) => ..., context)`: runs the
  /// command registered with `registerObjectCommand(command, ...)` in the
  /// test's `app.dart` against this object. Returns the JSON-decoded result.
  Future<dynamic> executeInBrowser(String command,
          [Map<String, Object?> context = const {}]) =>
      page.call(command, {...context, r'$objectId': objectId});

  /// Center in viewport (canvas element) coordinates.
  Future<math.Point<double>> getObjectCenter() async =>
      pointFromJson(await executeInBrowser('getObjectCenter'));

  Future<List<math.Point<double>>> getObjectCoords() async => [
        for (final p in await executeInBrowser('getObjectCoords') as List)
          pointFromJson(p)
      ];

  Future<ControlPoint> getObjectControlPoint(String controlName) async =>
      ControlPoint.fromJson(await executeInBrowser(
          'getObjectControlPoint', {'controlName': controlName}) as Map);

  Future<void> positionByLeftTop(XY point) =>
      executeInBrowser('positionByLeftTop', {'point': pointToJson(point)});

  Future<void> setPositionByOrigin(XY point, Object originX, Object originY) =>
      executeInBrowser('setPositionByOrigin', {
        'point': pointToJson(point),
        'originX': originX,
        'originY': originY,
      });

  /// TS `expect(objectSnapshot).toMatchObject(expected)`: [expected] uses
  /// the TS property names (read with `getProperty` in the browser).
  Future<void> expectObjectToMatch(Map<String, Object?> expected) async {
    final snapshot = await executeInBrowser(
        'snapshotProperties', {'keys': expected.keys.toList()}) as Map;
    expect(snapshot, matchesObject(expected));
  }
}

/// Port of utils/TextUtil.ts.
class TextUtil extends ObjectUtil {
  TextUtil(super.page, super.objectId);

  Future<math.Point<double>> getCanvasCursorPositionAt(int index) async =>
      pointFromJson(await executeInBrowser(
          'getCanvasCursorPositionAt', {'index': index}));

  Future<bool> isCursorActive() async =>
      await executeInBrowser('isCursorActive') as bool;
}

/// Jest/Playwright `toMatchObject`: maps match when every expected key
/// matches recursively (extra actual keys are ignored); lists must have the
/// same length and match element-wise; other values compare with `==`
/// (`1 == 1.0`).
Matcher matchesObject(Object? expected) => _MatchesObject(expected);

class _MatchesObject extends Matcher {
  _MatchesObject(this.expected);
  final Object? expected;

  static String? _mismatch(Object? actual, Object? expected, String path) {
    if (expected is Map) {
      if (actual is! Map) return '$path: expected a map, got $actual';
      for (final e in expected.entries) {
        if (!actual.containsKey(e.key)) return '$path.${e.key}: missing';
        final m = _mismatch(actual[e.key], e.value, '$path.${e.key}');
        if (m != null) return m;
      }
      return null;
    }
    if (expected is List) {
      if (actual is! List || actual.length != expected.length) {
        return '$path: expected $expected, got $actual';
      }
      for (var i = 0; i < expected.length; i++) {
        final m = _mismatch(actual[i], expected[i], '$path[$i]');
        if (m != null) return m;
      }
      return null;
    }
    return actual == expected ? null : '$path: expected $expected, got $actual';
  }

  @override
  bool matches(Object? item, Map matchState) {
    final m = _mismatch(item, expected, r'$');
    if (m != null) matchState['mismatch'] = m;
    return m == null;
  }

  @override
  Description describe(Description description) =>
      description.add('matches object ').addDescriptionOf(expected);

  @override
  Description describeMismatch(Object? item, Description mismatchDescription,
          Map matchState, bool verbose) =>
      mismatchDescription.add(matchState['mismatch'] as String? ?? '');
}
