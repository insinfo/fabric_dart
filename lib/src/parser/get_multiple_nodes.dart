// Port of fabric.js `src/parser/getMultipleNodes.ts`.

import 'package:web/web.dart' as web;

List<web.Element> getMultipleNodes(web.Document doc, List<String> nodeNames) {
  var nodeArray = <web.Element>[];
  for (var i = 0, len = nodeNames.length; i < len; i++) {
    final nodeName = nodeNames[i];
    final nodeList =
        doc.getElementsByTagNameNS('http://www.w3.org/2000/svg', nodeName);
    nodeArray = [
      ...nodeArray,
      for (var j = 0; j < nodeList.length; j++) nodeList.item(j)!,
    ];
  }
  return nodeArray;
}
