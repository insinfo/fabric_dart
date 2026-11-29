# Benchmark: fabric_dart × fabric.js

Compara o port (`fabric_dart`, compilado com `dart compile js`) com o build
original do upstream versionado em `test/assets/upstream_fabric/index.min.js`
(fabric.js 7.5.0-beta.1), no mesmo Chrome e na mesma máquina.

## Como rodar

```sh
dart run benchmark/run.dart                    # 3 rodadas completas + startup
dart run benchmark/run.dart --headful          # + 1 rodada com janela visível
dart run benchmark/run.dart --runs 1 --scale 0.2 --only b_,c_   # rodada rápida
dart run benchmark/run.dart --profile g_intersects             # perfil de CPU
```

O runner compila `web/dart_bench.dart` e `web/dart_startup.dart` com `-O4`
(modo produção) e `-O2` (referência) para `benchmark/build/`, sobe um servidor
estático na raiz do pacote, abre cada página num Chrome **novo** (puppeteer,
headless, `--js-flags=--expose-gc`) e lê os resultados expostos pela página
(`globalThis.__benchResults`). A saída vai para
`benchmark/results/<data>.{json,md}`. As amostras PNG e os dumps JSON/SVG usados
na verificação de equivalência ficam em `benchmark/build/artifacts/<data>/`.

Opções: `--runs N`, `--scale X` (multiplica as iterações), `--only prefixos`,
`--targets dartO4,dartO2,js`, `--startup-loads N`, `--headful`,
`--skip-build`, `--no-gc`, `--profile ID`, `--chrome caminho` (ou
`CHROME_EXECUTABLE`).
Padrão do Chrome: `C:\Program Files\Google\Chrome\Application\chrome.exe`.

## Estrutura

| arquivo | papel |
|---|---|
| `web/dart_bench.dart` / `web/dart.html` | cenários contra a API Dart (`?build=O4\|O2`) |
| `web/js_bench.js` / `web/js.html` | **os mesmos** cenários contra `globalThis.fabric` |
| `web/dart_startup.dart` / `web/startup_dart.html` | app mínimo (StaticCanvas + Rect), startup Dart |
| `web/startup_js.html` | mesmo app mínimo, inline, sobre `index.min.js` |
| `run.dart` | build, servidor, puppeteer, estatística, equivalência, relatório |

`dart_bench.dart` e `js_bench.js` são espelhos: mesmo PRNG (Park–Miller,
seed 12345), mesmos parâmetros, mesma ordem de chamadas. **Toda alteração em
um precisa ser replicada no outro.**

## Cenários

Cada cenário: `prepare` (uma vez, fora do tempo) → `warmup` + N iterações de
`setup` (fora do tempo, inclui `gc()`) → **`run` cronometrado com
`performance.now()`** → `teardown`. Promises/Futures retornados pelo `run`
(loadFromJSON, loadSVGFromString) são aguardados dentro do tempo.
Renders terminam com `getImageData(0,0,1,1)` dentro do tempo, para forçar o
término do trabalho de rasterização (sem isso só se mediria a gravação de
comandos).

**GC forçado:** por padrão o `setup` chama `gc()` antes de cada iteração, para
que o lixo de uma iteração não seja cobrado na seguinte. Em `h_filters_2d` isso
fica desligado nos dois lados: um GC completo logo antes de `applyFilters` faz
o V8 alternar o Convolute do upstream entre ~80 ms e ~360 ms (iterações
pares/ímpares), um artefato do harness e não do fabric.js. `--no-gc` desliga o
GC forçado em todos os cenários; as razões Dart/JS mudam pouco (±10–15%),
porque o tempo de GC passa a cair dentro da medição dos dois lados.

| id | o que mede |
|---|---|
| `a_create_1000/5000` | criar objetos mistos (Rect, Circle, Ellipse, Triangle, Polygon, Path, FabricText) + `canvas.add` com `renderOnAddRemove: false` |
| `b_render_N_nocache/cache` | `renderAll` 1000×800, `enableRetinaScaling: false`, com `objectCaching: false` e com o padrão (cache já aquecido) |
| `c_findTarget` / `c_getScenePoint` | 10.000 `MouseEvent` sintéticos sobre um `Canvas` com 1000 objetos |
| `d_toObject` / `d_toJSON` / `d_loadFromJSON` | serialização de 1000 objetos (`JSON.stringify`/`jsonEncode`) e reidratação |
| `e_loadSVG_*` / `e_toSVG_*` | `loadSVGFromString` e `canvas.toSVG()` de `car.svg` (maior, 534 KB), `gold-logo.svg` (paths/gradientes) e `clippath-7.svg` (clipPaths) |
| `f_textbox_*` / `f_itext_styles_*` | 200 Textbox (~200 caracteres, quebra de linha, cache de fonte limpo a cada iteração) e 100 IText com estilos por caractere: criação (initDimensions/measure) e render |
| `g_setCoords_bbox` / `g_intersects` | `setCoords`+`getBoundingRect` em 1000 objetos; `intersectsWithObject` em 10.000 pares fixos |
| `h_filters_2d` | `applyFilters` (Grayscale+Brightness+Convolute 3×3) numa `FabricImage` 1000×1000 gerada por canvas, backend 2D |
| startup | carga fria (sem cache HTTP) até o primeiro canvas renderizado, 15 cargas (a 1ª é descartada) |

## Equivalência

Cada cenário devolve um valor de verificação (contagem de objetos, hash dos
targets do hit-test, tamanho+hash do JSON e do SVG — com ids `CLIPPATH_<uid>`
normalizados —, hash de pixels do render/filtro). O relatório marca `equal`
somente se o valor for idêntico em todos os alvos e rodadas. Os renders de
amostra também são comparados pixel a pixel (pixelmatch, limiar 0.1). Se algo
divergir, `benchmark/build/artifacts/<data>/dump_differences.txt` mostra a
primeira diferença.

## Como interpretar

- **Dart/JS** = mediana do Dart -O4 ÷ mediana do JS: `> 1` → o port é mais lento.
- A tabela usa a mediana das medianas das rodadas; `p10–p90` mostra a
  dispersão dentro de uma rodada; *run spread* = (máx − mín) / mediana entre
  as rodadas. Spread acima de ~10% indica ruído (GPU, térmica, outras cargas):
  compare razões, não valores absolutos.
- Cenários de render (`b_*`, `f_*_render`) incluem rasterização da GPU, comum
  aos dois lados; a diferença ali é só o custo do JavaScript que gera os
  comandos, por isso as razões ficam mais perto de 1.
- Startup mede o bundle mínimo tree-shaken do Dart (o que um app real
  entregaria) contra o `index.min.js` completo do upstream.
- `--profile ID` grava um perfil de CPU (amostragem 100 µs) do cenário nos dois
  lados (o Dart usa um build `-O4 --no-minify` para ter nomes legíveis) e
  imprime as funções com maior tempo próprio e seus chamadores.

Limitações: uma máquina/um navegador; `performance.now()` tem resolução
reduzida (~0,1 ms) fora de contexto cross-origin-isolated — por isso cada
iteração agrupa muitas operações; o upstream é o bundle minificado oficial
(Rolldown/terser), o Dart é o dart2js da SDK em uso (veja o relatório).
