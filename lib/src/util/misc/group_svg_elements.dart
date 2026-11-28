// Port of fabric.js `src/util/misc/groupSVGElements.ts`.

import '../../shapes/group.dart';
import '../../shapes/object/fabric_object.dart';

/// TODO experiment with different layout manager and svg results ( fixed fit content )
/// Groups SVG elements (usually those retrieved from SVG document)
/// @param {FabricObject[]} elements FabricObject(s) parsed from svg, to group
/// @return {FabricObject | Group}
FabricObject groupSVGElements(
  List<FabricObject> elements, [
  Map<String, dynamic>? options,
]) {
  if (elements.length == 1) {
    return elements[0];
  }
  return Group(elements, options);
}
