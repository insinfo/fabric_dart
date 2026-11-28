// Port of fabric.js `vitest.extend.ts` custom matchers.
//
// Vitest snapshots are replaced by literal expected values copied from the
// `__snapshots__/*.snap` files into the Dart tests; the helpers below apply the
// same normalisations fabric applies before comparing.

import 'dart:math' as math;

import 'package:test/test.dart';

final RegExp _svgRe = RegExp(r'(SVGID|CLIPPATH|imageCrop)_[0-9]+');
final RegExp _svgXlinkHrefRe = RegExp(r'xlink:href="([^"]*)"');

String _basename(String link) =>
    link.split(RegExp(r'[\\/]')).last.replaceAll('"', '');

String _replaceLinks(String value) {
  var out = value;
  for (final m in _svgXlinkHrefRe.allMatches(value)) {
    out = out.replaceFirst(
        m.group(0)!, 'xlink:href="assets/${_basename(m.group(0)!)}"');
  }
  return out;
}

/// TS `sanitizeSVG`.
String sanitizeSVG(String value) =>
    _replaceLinks(value).replaceAll(_svgRe, 'SVGID');

/// Customiser signature of lodash `cloneDeepWith` used by fabric tests:
/// return non-null to replace the value.
typedef CloneCustomiser = Object? Function(Object? value, Object? key);

/// Deep clone of JSON-like data (`Map`/`List`/scalars) with a customiser.
Object? cloneDeepWith(Object? value, CloneCustomiser? customiser,
    [Object? key]) {
  final c = customiser?.call(value, key);
  if (c != null) return c;
  if (value is Map) {
    return <String, dynamic>{
      for (final e in value.entries)
        e.key.toString(): cloneDeepWith(e.value, customiser, e.key),
    };
  }
  if (value is List) {
    return [
      for (var i = 0; i < value.length; i++)
        cloneDeepWith(value[i], customiser, i),
    ];
  }
  return value;
}

/// TS `roundSnapshotOptions.cloneDeepWith`: rounds every number (JS
/// `Math.round`, i.e. .5 rounds towards +∞).
Object? roundNumbersCustomiser(Object? value, Object? key) =>
    value is num ? jsRound(value) : null;

/// JS `Math.round`.
num jsRound(num v) => (v + 0.5).floorToDouble();

/// Normalisation applied by `toMatchObjectSnapshot` on a serialized object
/// (`object.toObject()` output): drops `version`, rounds `width`/`height` to
/// 2 decimals and zeroes numeric `id`s.
Map<String, dynamic> objectSnapshot(Map<String, dynamic> serialized,
    {CloneCustomiser? customiser}) {
  final snap = Map<String, dynamic>.of(serialized)..remove('version');
  return cloneDeepWith(snap, (v, k) {
    final c = customiser?.call(v, k);
    if (c != null) return c;
    if ((k == 'width' || k == 'height') && v is num) {
      return jsRound(v * 100) / 100;
    }
    if (k == 'id' && v is num) return 0;
    return null;
  }) as Map<String, dynamic>;
}

/// TS `toEqualRoundedMatrix(expected, precision = 10)`.
Matcher equalsRoundedMatrix(List<num> expected, [int precision = 10]) =>
    _RoundedMatrixMatcher(expected, precision);

class _RoundedMatrixMatcher extends Matcher {
  _RoundedMatrixMatcher(this.expected, this.precision);
  final List<num> expected;
  final int precision;

  @override
  bool matches(Object? item, Map matchState) {
    if (item is! List || item.length != expected.length) return false;
    final error = math.pow(10, -precision);
    for (var i = 0; i < item.length; i++) {
      if (((item[i] as num) - expected[i]).abs() >= error) return false;
    }
    return true;
  }

  @override
  Description describe(Description description) => description
      .add('matrix rounded (precision $precision) to ')
      .addDescriptionOf(expected);
}

/// TS `toEqualSVG(expected)`.
Matcher equalsSVG(String expected) => _SvgMatcher(expected);

class _SvgMatcher extends Matcher {
  _SvgMatcher(this.expected);
  final String expected;

  @override
  bool matches(Object? item, Map matchState) =>
      item is String && sanitizeSVG(item) == sanitizeSVG(expected);

  @override
  Description describe(Description description) => description
      .add('SVG equal to normalized ')
      .addDescriptionOf(sanitizeSVG(expected));
}

/// TS `toSameImageObject(expected)`: compares serialized images ignoring the
/// directory part of `src`.
Matcher sameImageObject(Map<String, dynamic> expected) =>
    _SameImageMatcher(expected);

class _SameImageMatcher extends Matcher {
  _SameImageMatcher(this.expected);
  final Map<String, dynamic> expected;

  Map<String, dynamic> _norm(Map m) => <String, dynamic>{
        ...Map<String, dynamic>.from(m),
        'src': _basename('${m['src']}'),
      };

  @override
  bool matches(Object? item, Map matchState) =>
      item is Map && equals(_norm(expected)).matches(_norm(item), matchState);

  @override
  Description describe(Description description) => description
      .add('image object equal to ')
      .addDescriptionOf(_norm(expected));
}

/// `closeTo` for each element of a numeric list.
Matcher listCloseTo(List<num> expected, [num delta = 1e-10]) =>
    pairwiseCompare<num, num>(
        expected, (e, a) => (e - a).abs() <= delta, 'close to (±$delta)');

/// TS `expect(point).toEqual(new Point(x, y))`: exact `x`/`y` equality
/// (`Point` has no `==` in the port).
Matcher equalsPoint(num x, num y) => isA<Object>()
    .having((p) => (p as dynamic).x, 'x', equals(x))
    .having((p) => (p as dynamic).y, 'y', equals(y));
