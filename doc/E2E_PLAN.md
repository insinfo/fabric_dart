# Fase 4 — port dos e2e visuais (`packages/e2e`) e das extensões

Upstream: `referencies/fabric.js/packages/e2e` (Playwright + PNG snapshots) e as
extensões `packages/{aligning-guidelines,cropping-controls,gradient-controls,data-updaters}`.
`referencies/` é local e **nunca** vai para o git.

Leia antes: `doc/PORTING_GUIDE.md` (convenções do port) e `doc/TEST_PLAN.md`
(regras dos testes: falha = bug da lib, corrigir a lib comparando com o TS; não
enfraquecer o teste).

## Layout

| upstream | Dart |
|---|---|
| `tests/<a>/<b-c>/index.spec.ts` | `test/e2e/<a>/<b_c>/<b_c>_test.dart` (hífen → `_`, `drag&drop` → `drag_and_drop`, `issues/7056-x-y` → `issues/issue_7056_x_y`) |
| `tests/<a>/<b-c>/index.ts` (parte do browser) | `test/e2e/<a>/<b_c>/app.dart` (só no harness puppeteer) |
| `index.spec.ts-snapshots/*.png` | `test/e2e/<a>/<b_c>/snapshots/*.png` (**já copiados**, 585 PNGs) |
| `tests/visual-output/rendering/testcases/<x>.ts` | `test/e2e/visual_output/rendering/testcases/<x_snake>.dart` + um `<x_snake>_test.dart` que chama `runRenderTests(lista)` |
| `packages/<ext>/src/*.ts` | `lib/src/extensions/<ext_snake>/*.dart`, exportado por `lib/extensions.dart` (espelha `fabric/extensions`) |
| `packages/<ext>/src/*.spec.ts` | `test/extensions/<ext_snake>/<file_snake>_test.dart` |

## Dois harnesses

### 1. Render cases (sem input) — `dart test -p chrome`
`test/e2e/visual_output/rendering/render_case.dart`: `RenderTestType` (o parâmetro
`fabric` do `renderFunction` some — importe as classes) e `runRenderTests`, que
reproduz `index.ts`/`index.spec.ts` (canvas 800x600 **novo por caso** e `config.restoreDefaults()` no tearDown, como a página nova do Playwright;
`enableRetinaScaling: false`, clear/zoom 1/fundo branco/setDimensions, espera rAF,
screenshot = wrapper branco + lower + upper canvas). O passo "node" do upstream não
existe em Dart; `disabled: 'browser'` vira skip.

Helpers em `test/support/`:
- `pixelmatch.dart` — port do pixelmatch (comparador do Playwright, threshold 0.2,
  falha se `diffPixels/total > maxDiffPixelRatio`).
- `golden.dart` — `expectMatchesGolden`, `screenshotCanvas`, `decodeDataUrl`,
  `fetchPackageBytes`, `nextAnimationFrames`. Em falha imprime
  `E2E_ACTUAL <nome> <dataURL>`; extraia com
  `grep -o 'E2E_ACTUAL [^ ]* data:[^ ]*' log | awk '{print $3}' | sed 's/^data:image\/png;base64,//' | base64 -d > x.png`
  e abra o PNG com Read para comparar visualmente com o golden.
- `js_oracle.dart` (**só diagnóstico**) — `renderUpstream(jsBody, width:, height:)`
  roda o fabric.js original (`test/assets/upstream_fabric/index.min.js`, cópia
  do build 7.5.0-beta.1 — versionada, para o oráculo funcionar sem `referencies/`) no mesmo
  Chrome e devolve a imagem.

### Política de golden divergente
1. Dart falha o golden → rode o mesmo caso com `renderUpstream` (TS do
   `renderFunction` sem tipos) num teste temporário e compare com o golden.
2. JS upstream **passa** e Dart falha → **bug do port**: corrija `lib/`.
3. JS upstream **também falha** com razão parecida → diferença de plataforma
   (fontes do Windows, rasterizador). Compare Dart vs JS (`compareRgba`): se Dart ≈ JS,
   gere `snapshots_local/<mesmo nome>.png` a partir da saída **do JS** (nunca do Dart)
   e registre o caso na tabela "Goldens locais" abaixo. Se Dart ≠ JS, é bug do port.
4. Nunca aumente `percentage`/`maxDiffPixelRatio` nem desative caso para passar.
   Apague os testes temporários de oráculo ao terminar.

### 2. Interação (mouse/teclado reais) — puppeteer, `dart test -p vm test/e2e`
Espelha `fixtures/base.ts`, `setup/setupApp.ts`, `tests/test.ts`,
`utils/CanvasUtil.ts`, `utils/ObjectUtil.ts`. Construído pelo agente do harness;
documentação de uso fica em `test/e2e/support/README.md` (**leia antes de portar
controls/\*, text/\*, guidelines/\***).

- **Browser**: um único app dart2js, `test/e2e/app/main.dart` + `index.html` (port do
  `site/index.html`), compilado uma vez para `.dart_tool/e2e/main.dart.js` (~25 s; cache
  pelo `main.dart.js.deps`, só recompila se `lib/` ou um `app.dart` mudou).
  `?test=<pasta relativa a test/e2e>` escolhe o app em `test/e2e/app/registry.dart`.
  `test/e2e/app/test.dart` porta `tests/test.ts` (`before`/`beforeAll`/`after`/
  `afterAll`, `canvasMap`/`objectMap`, assets) e a ponte `globalThis.__e2e`
  (`setup`, `teardown`, `call(cmd, json)`).
- **Por teste**: `test/e2e/<path>/app.dart` (port do `index.ts` + `index.html` como
  `const html`) e `test/e2e/<path>/<nome>_test.dart` (`@TestOn('vm')`, port do
  `index.spec.ts`, mesmos títulos de test/step). Os closures de
  `executeInBrowser`/`page.evaluate` que usam fabric viram comandos nomeados
  registrados no `app.dart` (`registerCanvasCommand`/`registerObjectCommand`/
  `registerCommand`); os de `CanvasUtil`/`ObjectUtil`/`TextUtil` já são embutidos.
- **VM** (`test/e2e/support/`): servidor shelf_static na raiz do pacote, Chrome local via
  puppeteer (viewport 1280x720 — o efetivo do Playwright, pois `devices['Desktop Chrome']` sobrescreve o 900x700 do config —, DPR 1, contexto incógnito por teste), API estilo
  Playwright (`page.mouse/keyboard/locator`), `CanvasUtil`/`ObjectUtil`/`TextUtil`,
  `expectMatchesSnapshot` (pixelmatch 0.2, `maxDiffPixelRatio` 0.02; artefatos em
  `.dart_tool/e2e/failures/<id>/`), `expectSameBytes` (`toEqual` de buffers).
- **Oráculo** (só diagnóstico): `upstreamTest(name, jsApp, body)` roda o mesmo corpo
  contra o fabric.js upstream (`test/e2e/app/upstream.html` + `upstream_harness.js`).
- `tests/template-with-node`: só o passo `browser`; o passo `node` (node-canvas,
  `createNodeSnapshot`) não existe em Dart (documentado no teste).

Specs portadas: `template`, `template_with_node`, `selection/{drag_selection_style,
multi_selection_by_dragging, multi_selection_in_groups, selection_hit_region,
stale_state}`, `issues/{issue_7056_spray_brush_dots_jump_on_mouseup,
issue_7085_limited_to_canvas_size_zoom}` — 12 testes, todos passando, sem goldens
locais. `multi_selection_in_groups` difere do golden em até 1.0% (bordas das
seleções, abaixo de 0.02); o oráculo deu Dart×JS = 0 px e JS×golden idêntico →
plataforma.

Depois foram portadas também todas as demais specs: `controls/{cropping,
cropping_flipped, edge_resize, hit_regions, path_controls, polygon_controls,
viewport_rotation, rendering, linear_gradient}`, `guidelines/align_between_objects`
e `text/{adding_text, text_editing, drag_and_drop}` (drag&drop HTML5 nativo via
`Input.setInterceptDrags`/`dispatchDragEvent`, como o Playwright no Chromium;
snapshots JSON com `json_snapshot.dart`). `dragon.jpg` (upstream baixa de
fabricjs.com) é servido de `test/fixtures/` para a suíte rodar offline.
`tests/controls/touch-scrolling` não tem spec upstream (só `index.ts`, página de
verificação manual): o app foi portado e ganhou um teste automatizado NOVO com toque
real via CDP (`test/e2e/support/touch.dart`), conferido contra o JS upstream.
A extensão `westures-integration` foi portada junto com um port fiel do westures 1.1.1
(`lib/src/extensions/westures_integration/westures/`, MIT); como o upstream não tem
testes para ela, os unitários e o e2e de multitoque são novos.

## Status (fase 4 concluída)

| suíte | comando | resultado |
|---|---|---|
| render cases (14 arquivos de testcases + inline) | `dart test -p chrome test/e2e/visual_output` | todos passando; skips só `disabled: 'browser'` |
| extensões (5 specs + testes novos do westures) | `dart test -p chrome test/extensions` | 142 passando |
| interação (22 specs + touch-scrolling e westures novos) | `dart test -p vm test/e2e` | 45 passando |
| suíte browser completa | `dart test -p chrome` | 2684 passando, 10 skips justificados |

## Goldens locais (diferença de plataforma comprovada pelo oráculo)

| golden | razão Dart×golden | razão JS×golden | Dart×JS |
|---|---|---|---|
| `visual_output/rendering/snapshots_local/text/textDecorationShadow.png` (fonte serif padrão do Windows ≠ Linux; limite 0.005) | 0.01985 | 0.01985 | 0 px |
| `visual_output/rendering/snapshots_local/text/textBackgroundCharSpacing.png` (glifos Times bold do Windows; limite 0.01; casos canvas e SVG) | 0.01067 | 0.01067 | 0 px |
