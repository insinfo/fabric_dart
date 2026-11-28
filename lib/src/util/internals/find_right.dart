// Port of fabric.js `src/util/internals/findRight.ts`.

int findIndexRight<T>(
  List<T> array,
  bool Function(T value, int index, List<T> array) predicate,
) {
  for (var index = array.length - 1; index >= 0; index--) {
    if (predicate(array[index], index, array)) {
      return index;
    }
  }
  return -1;
}
