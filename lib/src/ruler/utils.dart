// Port of ruler.js 1.0.1 (MIT, Maor Frankel) — `ruler.prototype.utils`.
// Created by maor.frankel on 5/25/15.
import 'package:web/web.dart' as web;

/// `ruler.prototype.utils`.
///
/// PORT NOTE: `extend` is not ported: the options are the typed
/// `RulerOptions`, whose constructor defaults are the `defaultOptions`.
abstract final class RulerUtils {
  /// `val + 'px'` (with JS number formatting: `15px`, `NaNpx`).
  static String pixelize(num val) => '${jsNumberToString(val)}px';

  static web.Node prependChild(web.Node container, web.Node element) =>
      container.insertBefore(element, container.firstChild);

  /// Appends `' ' + name` to `className` for each name ([classNames] is a
  /// `String` or a `List<String>`).
  static T addClasss<T extends web.Element>(T element, Object classNames) {
    final names =
        classNames is List ? classNames.cast<String>() : [classNames as String];
    for (final name in names) {
      element.className += ' $name';
    }
    return element;
  }

  /// Removes the first occurrence of each name from `className` (JS
  /// `String.prototype.replace` with a string pattern).
  static T removeClasss<T extends web.Element>(T element, Object classNames) {
    var curCalsss = element.className;
    final names =
        classNames is List ? classNames.cast<String>() : [classNames as String];
    for (final name in names) {
      curCalsss = curCalsss.replaceFirst(name, '');
    }
    element.className = curCalsss;
    return element;
  }
}

/// JS `parseInt(String(value))` (base 10); `NaN` when there is no number.
double jsParseInt(Object? value) {
  if (value is int) return value.toDouble();
  if (value is double) {
    if (value.isNaN || value.isInfinite) return double.nan;
    return value.truncateToDouble();
  }
  final match = RegExp(r'^\s*([+-]?\d+)').firstMatch('${value ?? 'undefined'}');
  if (match == null) return double.nan;
  return double.parse(match.group(1)!);
}

/// JS `Math.round` (rounds .5 towards +∞); `NaN` stays `NaN`.
num jsRound(num value) {
  if (value is int) return value;
  if (value.isNaN || value.isInfinite) return value;
  return (value + 0.5).floor();
}

/// JS `Number.prototype.toString` (`100` instead of Dart's `100.0`).
String jsNumberToString(num v) {
  if (v is int) return v.toString();
  final d = v.toDouble();
  if (d.isNaN) return 'NaN';
  if (d.isInfinite) return d > 0 ? 'Infinity' : '-Infinity';
  if (d == d.truncateToDouble() && d.abs() < 1e21) return d.toInt().toString();
  return d.toString();
}
