## 0.1.1

- Performance (no API or behavior change; results checked identical to
  fabric.js by the benchmark, full test suite passing). Dart/JS time ratio,
  dart2js `-O4`, 0.1.0 → 0.1.1:
  - geometry: `intersectsWithObject` 2.59× → 0.44×, `setCoords` +
    `getBoundingRect` 2.08× → 0.95×, `findTarget` 1.05× → 0.56×,
    `getScenePoint` 1.56× → 1.14×;
  - serialization: `toObject` 3.02× → 1.05×, `toJSON` 3.45× → 1.96×,
    `loadFromJSON` 2.44× → 1.97×; object creation 2.40× → 1.55×;
  - SVG: `toSVG` 2.5–3× → 0.73–0.99×, `loadSVGFromString` 2.0–2.8× →
    1.6–2.0× (hand-written `parseFloat`/`parsePath` scanners);
  - text: `Textbox` creation 2.27× → 1.38×, styled `IText` 2.1–2.3× →
    1.7–1.8×; 2D filters 1.89× → 0.94×.
- README: performance section; `benchmark/` with the reproducible benchmark
  against the upstream build (not shipped in the package).

## 0.1.0

- Initial release: pure-Dart port (package:web) of Fabric.js 7.5.0-beta.1 —
  canvas object model, interactive editing (selection, transform controls,
  text editing, free drawing, filters), SVG import/export, JSON
  serialization.
- Official extensions (`package:fabric_dart/extensions.dart`): aligning
  guidelines, cropping controls, linear gradient controls, data updaters and
  the westures gesture integration (with a Dart port of westures 1.1.1).
- Independent ports: Font Face Observer 2.3.0, vanilla-context-menu 1.4.2 and
  ruler.js 1.0.1, with optional CSS injection.
- All upstream unit specs and the Playwright e2e suite ported and passing.
