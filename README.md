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

## License

MIT, like Fabric.js (see [LICENSE](LICENSE)). Bundled third-party ports keep
their own licenses, listed in the LICENSE file.
