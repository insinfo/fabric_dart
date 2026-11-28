// Port of fabric.js `src/util/internals/removeFromArray.ts`.

/// Removes value from an array.
/// Presence of value (and its position in an array) is determined via `Array.prototype.indexOf`
/// @param {Array} array
/// @param {*} value
/// @return {Array} original array
List<T> removeFromArray<T>(List<T> array, T value) {
  final idx = array.indexOf(value);
  if (idx != -1) {
    array.removeAt(idx);
  }
  return array;
}
