// Port of fabric.js `src/parser/percent.ts`.

import '../util/internals/if_na_n.dart';
import '../util/misc/cap_value.dart';
import 'js_compat.dart';

/// Will loosely accept as percent numbers that are not like
/// 3.4a%. This function does not check for the correctness of a percentage
/// but it checks that values that are in theory correct are or arent percentages
bool isPercent(String? value) {
  // /%$/ Matches strings that end with a percent sign (%)
  return value != null &&
      value.isNotEmpty &&
      RegExp(r'%$').hasMatch(value) &&
      parseFloat(value).isFinite;
}

/// Parse a percentage value in an svg.
/// @param value
/// @param fallback in case of not possible to parse the number
/// @returns ∈ [0, 1]
double parsePercent(Object? value, [double? valueIfNaN]) {
  final double parsed = value is num
      ? value.toDouble()
      : value is String
          ? parseFloat(value) / (isPercent(value) ? 100 : 1)
          : double.nan;
  return capValue(0, ifNaN(parsed, valueIfNaN), 1);
}
