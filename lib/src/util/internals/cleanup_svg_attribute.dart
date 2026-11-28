// Port of fabric.js `src/util/internals/cleanupSvgAttribute.ts`.

import '../../parser/constants.dart' show reNum;
import 'normalize_white_space.dart';

final RegExp _regex = RegExp('($reNum)', caseSensitive: false);

String cleanupSvgAttribute(String attributeValue) => normalizeWs(
      attributeValue
          .replaceAllMapped(_regex, (m) => ' ${m[1]} ')
          // replace annoying commas and arbitrary whitespace with single spaces
          .replaceAll(',', ' '),
    );
