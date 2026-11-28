// Port of fabric.js `src/parser/normalizeAttr.ts`.

import 'constants.dart';

String normalizeAttr(String attr) => attributesMap[attr] ?? attr;
