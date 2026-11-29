# Harness de interação e2e (puppeteer) — como portar uma spec

Porta `packages/e2e/{fixtures/base.ts, setup/setupApp.ts, tests/test.ts,
utils/CanvasUtil.ts, utils/ObjectUtil.ts, utils/TextUtil.ts, site/index.html,
playwright.config.ts}` para Dart. Mouse/teclado são **reais** (CDP via
`package:puppeteer`, Chrome local), como no Playwright.

```
dart test -p vm test/e2e                       # todas as specs de interação
dart test -p vm test/e2e/selection/stale_state # uma pasta
```

Variáveis de ambiente: `E2E_VERBOSE=1` (imprime a razão de cada comparação),
`E2E_SAVE_ALL=1` (grava actual/expected/diff também quando passa),
`E2E_FORCE_BUILD=1` (recompila o app), `E2E_HEADFUL=1` (Chrome visível),
`CHROME_EXECUTABLE=<path>` (padrão `C:\Program Files\Google\Chrome\Application\chrome.exe`;
nunca baixa Chromium).

## Arquitetura

```
test/e2e/app/                     ── roda no BROWSER (dart2js)
  index.html      site/index.html (body preto, wrapper branco, #canvas 800x600)
  main.dart       lê ?test=<id>, injeta o html do teste, roda setup(), instala a ponte
  test.dart       port de tests/test.ts: before/beforeAll/after/afterAll, canvasMap,
                  objectMap, getAssetName/getFixtureName/getAsset/getImage,
                  registerCommand/registerCanvasCommand/registerObjectCommand,
                  comandos embutidos, ponte globalThis.__e2e
  registry.dart   id → E2EApp(setup, html:)  (id = pasta relativa a test/e2e)
  upstream.html + upstream_harness.js   SÓ diagnóstico (oráculo fabric.js upstream)
test/e2e/<path>/app.dart          port do index.ts (+ index.html) e dos closures da spec
test/e2e/<path>/<nome>_test.dart  port do index.spec.ts  (@TestOn('vm'))
test/e2e/support/                 ── roda na VM
  e2e.dart        e2eSetup, e2eTest, step, expectMatchesSnapshot, upstreamTest (barrel)
  page.dart       E2EPage (mouse, keyboard, locator, evaluate, call, screenshot)
  canvas_util.dart / object_util.dart   CanvasUtil, ObjectUtil, TextUtil, matchesObject
  snapshot.dart   comparação PNG (pixelmatch 0.2 + maxDiffPixelRatio), artefatos
  json_snapshot.dart  snapshots JSON/texto (JSON.stringify(x, null, 2), comparação exata)
  touch.dart      toque real via CDP: Touchscreen, TouchEventRecorder, waitScrollSettled
                  (import próprio, fora do barrel; ver "Toque")
  build.dart      dart compile js com cache;  server.dart  shelf_static
```

Fluxo de cada `e2eTest` (= fixture `page` do `fixtures/base.ts`):
1. 1ª vez no arquivo: compila o app se preciso (`.dart_tool/e2e/main.dart.js`, ~25 s;
   cache por mtime dos arquivos listados em `main.dart.js.deps` — só recompila se
   algo de `lib/` ou de um `app.dart` mudou; lock de arquivo entre isolates/processos),
   sobe o servidor (raiz do pacote + `/e2e_app/` → `.dart_tool/e2e/`) e lança o Chrome
   headless (viewport 900x700, deviceScaleFactor 1).
2. Novo browser context (incógnito) + página; `goto /test/e2e/app/index.html?test=<id>`;
   aguarda `__e2e.setup()` (= `__setupFabricHook`: todos os `before*`).
3. Roda o corpo; depois `__e2e.teardown()` (`after*`) e fecha o contexto.

A página tem `body { margin: 0 }`: coordenadas do mouse na página == coordenadas do
canvas, como no upstream.

## Portando uma spec — passo a passo

Exemplo: `tests/foo/bar-baz/{index.ts, index.html?, index.spec.ts}` →
`test/e2e/foo/bar_baz/` (tabela de nomes em `doc/E2E_PLAN.md`; snapshots já copiados
em `snapshots/`).

### 1. `app.dart` (browser) — port do `index.ts`

```dart
// Runs in the **BROWSER**. Port of tests/foo/bar-baz/index.ts.
import 'package:fabric_dart/fabric_dart.dart';

import '../../app/test.dart';

/// Só se existir index.html (substitui o body do site).
const String html = '<canvas id="canvas" width="800" height="600"></canvas>';

void setup() {
  beforeAll((canvas) {
    final rect = Rect({'width': 50, 'height': 50, 'fill': 'blue'});
    canvas.add([rect]);
    return {'rect': rect};       // chaves acessíveis por ObjectUtil(page, 'rect')
  }, {'enableRetinaScaling': false});  // opções do Canvas (Map, chaves do TS)

  // closures que a spec roda com executeInBrowser/page.evaluate viram comandos:
  registerCanvasCommand('setZoom', (canvas, args) {
    canvas.setZoom((args['zoom'] as num).toDouble());
    canvas.renderAll();
    return null;                 // valor de retorno → JSON (Point → {x,y}, etc.)
  });
  registerObjectCommand('readAngle', (object, args) => object.angle);
  registerCommand('global', (args) => ...);   // page.evaluate sem canvas/objeto
}
```

- `before(selector, (el) => (canvas: ..., objects: {...}))`, `after(selector, cb)`,
  `afterAll(cb)` existem como no TS. `getImage('x.png')`, `getAsset('x.svg')`,
  `getAssetName`, `getFixtureName` servem `test/fixtures/` e `test/visual/assets/`.
- Os comandos recebem `args` já decodificados de JSON (números chegam como `num`:
  converta com `.toDouble()`); pontos com `pointFromJson(args['p'])`.
- Embutidos (não registre de novo): `renderAll`, `makeBoundingBoxFromPoints`,
  `getObjectCenter`, `getObjectCoords`, `getObjectControlPoint`, `positionByLeftTop`,
  `setPositionByOrigin`, `snapshotProperties`, `getCanvasCursorPositionAt`,
  `isCursorActive`. Nomes de comando são globais por app; duplicar lança erro.
- Código que no TS é JS puro sem fabric (ex.: sobrescrever `Math.random`) pode ficar
  como JS em `page.evaluate('() => {...}')` (dart2js usa `Math.random()` em
  `Random().nextDouble()`).

### 2. Registrar em `test/e2e/app/registry.dart`

Import com prefixo + entrada `'foo/bar_baz': E2EApp(bar_baz.setup, html: bar_baz.html)`
(ordem alfabética). **Outros agentes editam este arquivo: use Edit, não reescreva.**

### 3. `<nome>_test.dart` (VM) — port do `index.spec.ts`

```dart
// Port of packages/e2e/tests/foo/bar-baz/index.spec.ts (browser app: app.dart).
@TestOn('vm')
library;

import 'dart:math' as math;

import '../../support/e2e.dart';

void main() {
  e2eSetup('foo/bar_baz');

  e2eTest('mesmo título do TS', (page, canvasUtil) async {
    final rectUtil = ObjectUtil(page, 'rect');
    await step('mesmo título do test.step', () async {
      final c = await rectUtil.getObjectCenter();
      await canvasUtil.clickAndDrag(c, math.Point(c.x + 50, c.y), 20);
    });
    expectMatchesSnapshot(await canvasUtil.screenshot(), '01-moved.png');
  });
}
```

Equivalências:

| Playwright (TS) | Dart |
|---|---|
| `test(name, async ({page, canvasUtil}) => …)` | `e2eTest(name, (page, canvasUtil) async {…})` |
| `test.step(t, fn)` | `step(t, fn)` |
| `page.mouse.move(x, y, {steps})` / `down()` / `up()` / `dblclick(x, y)` | `page.mouse.move(x, y, steps: n)` / `down()` / `up()` / `dblclick(x, y)` |
| `page.keyboard.press('Control+KeyC')`, `type`, `down`, `up`, `insertText` | idem (semântica do Playwright: sem texto com Control/Alt/Meta) |
| `page.locator('canvas').nth(1).click({position, modifiers})` | `page.locator('canvas').nth(1).click(position: math.Point(x, y), modifiers: ['Shift'])` (também `hover`, `dblclick`, `dragTo`, `boundingBox`, `screenshot`, `filter(has:)`) |
| `canvasUtil.upperCanvas.boundingBox()` | `canvasUtil.upperCanvas.boundingBox()` → `BoundingBox(x, y, width, height)` |
| `canvasUtil.executeInBrowser((canvas, ctx) => …, ctx)` | `canvasUtil.executeInBrowser('nomeDoComando', {...ctx})` |
| `objectUtil.executeInBrowser((obj, ctx) => …, ctx)` | `objectUtil.executeInBrowser('nomeDoComando', {...ctx})` |
| `page.evaluate(() => …fabric…)` | `page.call('nomeDoComando', {...})` |
| `page.evaluate(() => …JS puro…)` | `page.evaluate('() => …')` |
| `new CanvasUtil(page, 'canvas')`, `new ObjectUtil(page, 'id')`, `new TextUtil(page, 'id')` | `CanvasUtil(page, 'canvas')`, `ObjectUtil(page, 'id')`, `TextUtil(page, 'id')` |
| `objectUtil.expectObjectToMatch({selectionStart: 3})` | idem com `Map` (chaves do TS, lidas por `getProperty`) |
| `expect(buf).toMatchSnapshot({name, maxDiffPixelRatio})` | `expectMatchesSnapshot(buf, name, maxDiffPixelRatio: r)` (padrão 0.02) |
| `expect(buf, 'msg').toMatchSnapshot(...)` | `expectMatchesSnapshot(buf, name, reason: 'msg')` |
| `expect(a).toEqual(b)` / `.not.toEqual(b)` em buffers | `expectSameBytes(a, b)` / `expectSameBytes(a, b, equal: false)` |
| `page.screenshot()` | `page.screenshot()` |
| `expect(JSON.stringify(x, null, 2)).toMatchSnapshot({name: 'x.json'})` | `expectMatchesJsonSnapshot(x, 'x.json')` (ver "Snapshots JSON/texto") |
| `expect(texto).toMatchSnapshot({name})` | `expectMatchesTextSnapshot(texto, name)` |
| algo sem equivalente | `page.raw` (puppeteer `Page`) |

`{x, y}` na VM é `math.Point<num>` (`XY`); `getObjectControlPoint` devolve
`ControlPoint` (ponto + `corner`/`touchCorner`).

Diferenças de Playwright documentadas: `locator.dragTo` faz down/move/up com o mouse
(o Playwright também emula drag&drop HTML5 nativo via CDP — ver "Drag & drop nativo"
abaixo; ligue `page.mouse.nativeDragAndDrop = true` se a spec depender de
`dragstart`/`dragenter`/`drop`/`dragend`). `test.describe.configure`, `retries` e
`toHaveScreenshot` (espera estabilizar) não existem — porte `toHaveScreenshot` como
`expectMatchesSnapshot(await page.screenshot(), ...)`.

**Viewport**: o `playwright.config.ts` declara `use.viewport` 900x700, mas o projeto
`chromium` espalha `devices['Desktop Chrome']` por cima (viewport **1280x720**) — é o
tamanho dos goldens de `page.screenshot()` (ex.: `text/drag_and_drop` 6 e 7). O harness
abre a página em 900x700; specs que comparam `page.screenshot()` chamam
`page.raw.setViewport(pp.DeviceViewport(width: 1280, height: 720))` no início (ver
`setupPlaywrightPage` em `text/drag_and_drop/drag_and_drop_test.dart`).

#### Drag & drop nativo (`page.mouse.nativeDragAndDrop`)

No Chromium o Playwright intercepta o drag nativo em **todo** `mouse.move` com o botão
esquerdo pressionado (`server/chromium/crDragDrop.ts` + `crInput.ts`), e o harness
reproduz o mesmo protocolo quando `page.mouse.nativeDragAndDrop = true` (desligado
por padrão para não mudar as specs já portadas; ligue no início do teste):

1. cada passo de `move` com o botão esquerdo pressionado e sem drag em curso: instala
   listeners `mousemove`/`dragstart` (captura em `window`), liga
   `Input.setInterceptDrags`, envia o `mouseMoved` e, se a página iniciou um drag não
   cancelado, guarda o `DragData` de `Input.dragIntercepted` e envia
   `Input.dispatchDragEvent` `dragEnter` no mesmo ponto;
2. com drag em curso: cada passo de `move` vira `dragOver` (sem `mouseMoved`), `down`
   é ignorado e `up` vira `drop` (sem `mouseReleased`, como no Playwright);
3. `click`/`dblclick` movem sem interceptação (`forClick`); `locator.dragTo` herda
   tudo (move único até o alvo → `dragEnter` + `drop` no alvo).

Nesse modo todos os eventos de mouse vão direto por CDP (`page.raw.mouse` não fica
sincronizado — não misture). `canvas.dispatchEvent('dragstart', {dataTransfer})` do
Playwright = `new DragEvent(type, {bubbles: true, cancelable: true, composed: true,
...init})` despachado no elemento (ex.: `dispatchDragStartAndWaitForDataTransfer`
em `text/drag_and_drop`). Validado pelos snapshots JSON de eventos de
`text/drag_and_drop` (sequência `dragstart`/`dragenter`/`dragleave`/`drop`/`dragend`
idêntica ao upstream).

#### Toque (`touch.dart`, `import '../../support/touch.dart'`)

Não é port de util do upstream (o Playwright só tem `touchscreen.tap`). Toque **real**:
os eventos passam pelo pipeline de input do Chrome, então toques não cancelados geram
gestos nativos (rolagem) respeitando `touch-action`, também no headless.

- `final touch = Touchscreen(page); await touch.enable();` =
  `Emulation.setTouchEmulationEnabled` (o `hasTouch` do Playwright).
- `touch.drag(from, to, steps: 10)` (um dedo); multitoque com
  `start([TouchFinger(id, p), ...])` / `move([...])` / `end([ids])` =
  `Input.dispatchTouchEvent` (dedos não listados em `move` ficam parados; `end()` sem
  args levanta todos).
- `TouchEventRecorder(page)..install()` grava `touchstart/move/end/cancel` vistos em
  `window` (listener passivo, fase bubble: roda depois dos listeners do fabric) com
  `defaultPrevented`; `take()` devolve e limpa.
- `scrollY(page)` / `waitScrollSettled(page)` (a rolagem nativa é assíncrona: espera
  `scrollY` estável por 10 frames).
- Limitação: `Input.synthesizeScrollGesture` com `gestureSourceType: touch` só entrega
  touchstart/touchend e não rola (Chrome headless, mesmo fora do canvas) — não use.
  Exemplo: `test/e2e/controls/touch_scrolling/touch_scrolling_test.dart`.
- Multitoque (pinça, rotação, toque duplo/triplo com 2 dedos): cada `move` vira um
  `pointermove` `pointerType: 'touch'` por dedo movido; espere ~1 frame entre `move`s
  para o Chrome não coalescer os pointermoves. Com a emulação ligada
  `matchMedia('(pointer: coarse)')` passa a casar (ligue-a **antes** de criar o que lê
  isso, ex. o `Smoothable` do westures). Exemplo:
  `test/e2e/extensions/westures_integration/westures_integration_test.dart`.

#### Snapshots JSON/texto (`json_snapshot.dart`, exportado por `e2e.dart`)

- `expectMatchesJsonSnapshot(value, 'x.json', reason:)` = TS
  `expect(JSON.stringify(value, null, 2)).toMatchSnapshot({name: 'x.json'})`;
  `value` é o JSON decodificado que `page.call`/`executeInBrowser` devolvem.
- `jsonStringify(value)` = `JSON.stringify(value, null, 2)` (doubles inteiros sem
  `.0`, como números JS); `expectMatchesTextSnapshot(texto, name)` para strings.
- Golden `snapshots[_local]/<name>` (nome do arquivo em disco, já sanitizado pelo
  Playwright: `3.events.json` → `3-events.json`); comparação **exata** (CRLF do golden
  normalizado). Falha grava o texto atual em `.dart_tool/e2e/failures/<id>/<name>` e
  mostra a 1ª linha diferente; `E2E_SAVE_ALL=1` grava sempre (no `upstreamTest`, em
  `failures/upstream/<id>/`, de onde sai um `snapshots_local` gerado pelo JS).
- O `JSON.stringify` do lado do browser é responsabilidade do `app.dart`: objetos com
  `toJSON` sobrescrito, `undefined` omitido (no Dart costuma ser `null` — documente),
  eventos DOM → `{"isTrusted": ...}` (ver `_jsonValue` em `text/drag_and_drop/app.dart`).

### 4. Rodar e falhas de golden

Falha grava `actual`/`expected`/`diff` em `.dart_tool/e2e/failures/<id>/` (o caminho
sai na mensagem; abra os PNGs com Read). Política (`doc/E2E_PLAN.md`): falha = bug do
port até prova em contrário. Para separar de diferença de plataforma, rode **o mesmo
corpo** contra o fabric.js upstream num teste temporário:

```dart
const jsApp = r'''
const { Rect } = fabric;              // index.ts sem tipos, imports → fabric.*
beforeAll((canvas) => { ...; return { rect }; }, { enableRetinaScaling: false });
registerCanvasCommand('setZoom', (canvas, { zoom }) => { ... });  // mesmos nomes
''';
upstreamTest('js', jsApp, (page, canvasUtil) => body(page, canvasUtil));
```

`upstreamTest` usa `test/e2e/app/upstream.html` (UMD `test/assets/upstream_fabric/index.min.js`
+ `upstream_harness.js`, com os mesmos comandos embutidos); com `E2E_VERBOSE=1` imprime
a razão JS×golden e com `E2E_SAVE_ALL=1` grava a saída do JS em
`.dart_tool/e2e/failures/upstream/<id>/<nome>-actual.png`. Compare Dart×JS guardando os
PNGs dos dois e usando `RgbaImage.decode` + `compareRgba` (`test/support/pixelmatch.dart`).
Se o JS também falha e Dart ≈ JS: copie a saída do JS para
`test/e2e/<id>/snapshots_local/<nome>.png` e registre na tabela do E2E_PLAN.md. Se o JS
passa: corrija `lib/`. Apague o teste temporário. Nunca aumente `maxDiffPixelRatio`.
