// Port of fabric.js `src/parser/getTagName.ts`.

import 'package:web/web.dart' as web;

String getTagName(web.Element node) => node.tagName.replaceFirst('svg:', '');
