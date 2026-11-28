// Port of fabric.js `src/parser/typedefs.ts`.

import 'package:web/web.dart' as web;

import '../shapes/object/fabric_object.dart';

/// TS: `SVGParsingOutput` (object literal type -> class).
class SVGParsingOutput {
  SVGParsingOutput({
    required this.objects,
    required this.options,
    required this.elements,
    required this.allElements,
  });

  List<FabricObject?> objects;
  Map<String, dynamic> options;
  List<web.Element> elements;
  List<web.Element> allElements;
}

typedef TSvgReviverCallback = void Function(
  web.Element element,
  FabricObject fabricObject,
);

typedef CSSRules = Map<String, Map<String, String>>;
