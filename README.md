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

## Other ports

Three small JS libraries are ported too (pure Dart, `package:web` only). They
are independent of Fabric and are **not** exported by `fabric_dart.dart`; each
has its own library and keeps the original license next to its sources
(`lib/src/<lib>/LICENSE`):

| Library | Import | Source |
|---|---|---|
| Font Face Observer 2.3.0 (BSD-2-Clause, Bram Stein) | `package:fabric_dart/font_face_observer.dart` | `lib/src/font_face_observer/` |
| vanilla-context-menu 1.4.2 (MIT, Stan Georgian) | `package:fabric_dart/vanilla_context_menu.dart` | `lib/src/vanilla_context_menu/` |
| ruler.js 1.0.1 (MIT, Maor Frankel) | `package:fabric_dart/ruler.dart` | `lib/src/ruler/` |

```dart
await FontFaceObserver('Roboto', const FontFaceObserverDescriptors(weight: 'bold'))
    .load(null, 15000);

VanillaContextMenu(ConfigurableOptions(scope: viewport, menuItems: [
  MenuOption(label: 'Copy', callback: (web.MouseEvent e) => copy()),
  MenuItem.hr,
  MenuOption(label: 'Paste', callback: (e) => paste(e)),
]));

final ruler = Ruler(RulerOptions(container: stage, fontSize: '7px', strokeStyle: 'black'));
ruler.api.setSpace(zoom);
```

**CSS is optional.** The main libraries never create a `<style>` (the JS
vanilla-context-menu injects one at load time; ruler.js uses none). Choose one:

1. **No CSS / your own CSS** — style the classes yourself (`style` in
   `vanilla_context_menu.dart` lists the menu's CSS-module class names, the
   ruler uses `rul_*`). Nothing CSS-related is compiled into your app.
2. **Link the package file** — `lib/css/vanilla_context_menu.css` and
   `lib/css/ruler.css` are served by a web build at
   `packages/fabric_dart/css/vanilla_context_menu.css` /
   `packages/fabric_dart/css/ruler.css`:
   `<link rel="stylesheet" href="packages/fabric_dart/css/ruler.css">`.
3. **Inject from Dart** — `import 'package:fabric_dart/vanilla_context_menu_css.dart';`
   then `injectVanillaContextMenuCss({String? nonce})`, or
   `import 'package:fabric_dart/ruler_css.dart';` then
   `injectRulerCss({String? nonce})`. Idempotent (one `<style id>` appended to
   `<head>`). Only these libraries reference the CSS strings, so dart2js
   tree-shakes them away from apps that do not import them
   (`test/css_tree_shaking_test.dart` checks it; ~4.9 KB of `-O2` output).

## Tests

```sh
# unit specs, extension specs and visual rendering cases (golden PNGs)
dart test -p chrome

# interaction e2e (real mouse/keyboard via puppeteer + local Chrome)
dart test -p vm test/e2e

# tree-shaking of the optional CSS of the other ports (dart compile js -O2)
dart test -p vm test/css_tree_shaking_test.dart
```

All upstream specs (`*.spec.ts`/`*.test.ts`) and the Playwright e2e suite
(`packages/e2e`, compared pixel by pixel with the upstream PNG snapshots) are
ported; see [doc/TEST_PLAN.md](doc/TEST_PLAN.md) and
[doc/E2E_PLAN.md](doc/E2E_PLAN.md).

## Performance

Measured against the original fabric.js 7.5.0-beta.1 build (`index.min.js`)
running the **same scenarios in the same Chrome**, with the port compiled by
dart2js `-O4`. Every scenario checks that both produce identical results
(object counts, JSON/SVG hashes, rendered pixels). Ratio = Dart time / JS
time: **below 1× the port is faster**.

| scenario | Dart `-O4` | fabric.js | Dart/JS | Dart/JS in 0.1.0 |
|---|---:|---:|---:|---:|
| render 1000 objects (cache / no cache) | 41.4 / 35.9 ms | 40.4 / 33.4 ms | **1.02× / 1.07×** | 1.03× / 1.10× |
| render 5000 objects (cache / no cache) | 105.9 / 196.3 ms | 105.3 / 184.8 ms | **1.01× / 1.06×** | 1.00× / 1.07× |
| `findTarget`, 10k points over 1000 objects | 1208 ms | 2170 ms | **0.56×** | 1.05× |
| `getScenePoint`, 10k points | 127 ms | 112 ms | **1.14×** | 1.56× |
| create + add 1000 / 5000 mixed objects | 60.9 / 262 ms | 39.2 / 191 ms | **1.55× / 1.37×** | 2.40× / 2.29× |
| `toObject` / `toJSON` (1000 objects) | 4.6 / 10.8 ms | 4.4 / 5.5 ms | **1.05× / 1.96×** | 3.02× / 3.45× |
| `loadFromJSON` (1000 objects) | 115 ms | 58.5 ms | **1.97×** | 2.44× |
| `loadSVGFromString` car / gold-logo / clippath-7 | 104 / 335 / 14.4 ms | 64 / 171 / 7.8 ms | **1.62× / 1.96× / 1.84×** | 1.97× / 2.78× / 2.24× |
| `toSVG` car / gold-logo / clippath-7 | 13.6 / 103 / 1.9 ms | 13.7 / 141 / 2.5 ms | **0.99× / 0.73× / 0.76×** | 2.47× / 2.96× / 2.52× |
| create 200 wrapping `Textbox` / render them | 228 / 29.0 ms | 165 / 24.2 ms | **1.38× / 1.20×** | 2.27× / 1.28× |
| 100 `IText` with per-char styles: create / render | 139 / 256 ms | 81.3 / 141 ms | **1.71× / 1.81×** | 2.26× / 2.11× |
| `setCoords` + `getBoundingRect` ×1000 | 12.5 ms | 13.1 ms | **0.95×** | 2.08× |
| `intersectsWithObject`, 10k pairs | 10.4 ms | 23.9 ms | **0.44×** | 2.59× |
| 2D filters (Grayscale + Brightness + Convolute, 1000×1000) | 105 ms | 112 ms | **0.94×** | 1.89× |

Startup (cold load, script tag → first canvas ready) is the same: 36.8 ms
(Dart) vs 38.5 ms (JS). Bundle size depends on what you use, since dart2js
tree-shakes: a minimal app (`StaticCanvas` + `Rect`) is 57.6 KB gzip, an app
using almost the whole API 187 KB gzip; the full fabric.js build is 93 KB gzip.
Use `-O4` in production (`-O2` is up to 2× slower on the CPU-heavy scenarios).

Measured on an Intel i5-10500T, Windows 11, Chrome 158, Dart 3.6.2 (median of
3 headless runs). Reproduce with `dart run benchmark/run.dart`; see
[benchmark/README.md](benchmark/README.md) and the raw results in
[benchmark/results/](benchmark/results/).

## License

MIT, like Fabric.js (see [LICENSE](LICENSE)). Bundled third-party ports keep
their own licenses, listed in the LICENSE file.
