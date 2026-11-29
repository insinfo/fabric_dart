# Fabric for Dart

`fabric_dart` is a pure-Dart port of [Fabric.js](https://github.com/fabricjs/fabric.js)
(7.5.0-beta.1) for Dart web applications: an object model on top of the HTML5
canvas, interactive editing (selection, transform controls, text editing, free
drawing) and an SVG-to-canvas parser.

The only runtime dependency is [`package:web`](https://pub.dev/packages/web)
(`dart:js_interop`); no `dart:html`.

```dart
import 'package:fabric_dart/fabric_dart.dart';

void main() {
  final canvas = Canvas('c');
  canvas.add([Rect({
    'left': 100,
    'top': 100,
    'width': 120,
    'height': 80,
    'fill': 'tomato',
  })]);
}
```

## Porting notes

The port mirrors the original source tree file by file. The conventions used
(naming of `_private` members as `$member`, string-keyed property access, option
maps, class registry, events) are documented in
[doc/PORTING_GUIDE.md](doc/PORTING_GUIDE.md).

## Extensions

The official Fabric.js extensions are ported too and exported by
`package:fabric_dart/extensions.dart` (mirrors `fabric/extensions`):
aligning guidelines, cropping controls, linear gradient controls, the data
updaters (origin / gradient migration of serialized data) and the westures
integration (pinch / rotate / double and triple tap). The gesture recognizer it
needs is a Dart port of [westures](https://github.com/mvanderkamp/westures)
1.1.1 (MIT), so no JS library is required.

## Tests

```sh
# unit specs, extension specs and visual rendering cases (golden PNGs)
dart test -p chrome

# interaction e2e (real mouse/keyboard via puppeteer + local Chrome)
dart test -p vm test/e2e
```

All upstream specs (`*.spec.ts`/`*.test.ts`) and the Playwright e2e suite
(`packages/e2e`, compared pixel by pixel with the upstream PNG snapshots) are
ported; see [doc/TEST_PLAN.md](doc/TEST_PLAN.md) and
[doc/E2E_PLAN.md](doc/E2E_PLAN.md).

## License

MIT, like Fabric.js. The original sources are kept in `referencies/fabric.js`
for comparison only.
