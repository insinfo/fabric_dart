# Guia de Port — fabric.js (TypeScript) → `fabric_dart` (Dart web puro)

Fonte de referência: `referencies/fabric.js/packages/core/src` (fabric 7.5.0-beta.1).
Alvo: pacote `fabric_dart` em `lib/`, **única dependência de runtime `web: ^1.1.1`**
(`package:web` + `dart:js_interop`). **Proibido `dart:html`**, `dart:js`, `package:js`.
SDK: Dart 3.6 (`environment: sdk ^3.6.0`).

O port é **fiel**: mesma estrutura de arquivos, mesmos nomes de classes,
métodos, propriedades e chaves de serialização, mesma lógica e mesma ordem de
operações. Não “melhore”, não simplifique algoritmos, não remova features.
Preserve os doc-comments do original (em inglês, como no fonte).

Arquivos-base já escritos (use-os, não os reescreva):
`lib/src/observable.dart`, `lib/src/common_methods.dart`,
`lib/src/class_registry.dart`, `lib/src/util/internals/console.dart`.

---

## 1. Mapeamento de arquivos (1 arquivo TS → 1 arquivo Dart)

Regra: cada segmento vira snake_case minúsculo (`ObjectGeometry` → `object_geometry`,
`IText` → `i_text`, `DOMManagers` → `dom_managers`, `canvas_gestures.mixin` →
`canvas_gestures_mixin`). Cada arquivo Dart é uma **biblioteca própria** que importa
por caminho relativo o que precisa. Tabela completa no fim (§12). Arquivos `index.ts`
que só reexportam viram `index.dart` com `export`s.

Não portar: `*.spec.ts`, `*.test.ts`, `*.fixtures.ts`, `benchmarks/`, `parkinglot/`,
`mixins/eraser_brush.mixin.ts` (extensão), `__snapshots__`.

## 2. Imports padrão (sempre com prefixo, para evitar colisões)

```dart
import 'dart:math' as math;          // NUNCA sem prefixo (math.Point colide com Point)
import 'dart:js_interop';
import 'package:web/web.dart' as web; // NUNCA sem prefixo (web.Text, web.Image...)
```

## 3. Nomes

| TS | Dart |
|---|---|
| classes, funções, constantes exportadas | **mesmo nome** (`FabricObject`, `Rect`, `FabricImage`, `FabricText`, `IText`, `Point`, `Pattern`, `Gradient`, `Color`, `multiplyTransformMatrices`, `iMatrix`, `LEFT`, `kRect`...) |
| membro de classe com prefixo `_` / `__` (`_render`, `_set`, `__corner`, `_objects`) | prefixo `$` / `$$` (**`$render`, `$set`, `$$corner`, `$objects`**) — público em Dart para permitir override entre bibliotecas |
| `#campoPrivadoJS` / helpers locais não exportados de um módulo | `_nome` (privado de biblioteca) |
| `static type = 'Rect'` | `static const String classType = 'Rect';` (instância não pode ter `type` e estático `type` juntos) |
| getter de instância `get type()` (legado, minúsculo) | `String get type` (mesma lógica) |
| `(this.constructor as typeof X).foo` (estático polimórfico) | getter/método de instância **`constructorFoo`**: `constructorType`, `constructorCacheProperties`, `constructorStateProperties`, `constructorGetDefaults()`, `constructorLayoutProperties`, `constructorCustomProperties`, `constructorCreateControls()`, `constructorOwnDefaults`. Cada classe que no TS declara o estático sobrescreve o getter retornando o seu estático |
| `FabricObject` de `shapes/Object/Object.ts` | **`BaseFabricObject`** (em `object.dart`) |
| `FabricObject` de `shapes/Object/FabricObject.ts` | **`FabricObject`** (`class FabricObject extends InteractiveFabricObject with FabricObjectSVGExportMixin`) |
| tipos de outros objetos dentro de Object/ObjectGeometry/InteractiveObject (`clipPath: FabricObject`, `group: Group`) | use `FabricObject` / `Group` (classe final); faça `this as FabricObject` quando necessário |
| sobrecargas TS | parâmetros opcionais / `Object` + checagem de tipo; se impossível, método com sufixo descritivo (documente) |
| `on(handlersMap)`, `once(map)`, `off(map)` | `onMany`, `onceMany`, `offMany` (já em `observable.dart`) |
| palavras reservadas Dart usadas como nome (`default`, `is`, `in`, `new`, `class`...) | sufixo `$` (`default$`) |

Estáticos não são herdados em Dart: se o TS acessa `Rect.cacheProperties` e Rect não declara, use
`FabricObject.cacheProperties`. `getDefaults()` explícito:
`static Map<String, dynamic> getDefaults() => {...FabricObject.getDefaults(), ...Rect.ownDefaults};`

## 4. Sistema de propriedades dinâmicas (OBRIGATÓRIO)

fabric.js lê/escreve propriedades por string (`this[key]`, `pick`, `stateProperties`,
`toObject`, `animate`, `Object.assign(this, defaults)`). `CommonMethods` define:

- `Object? getProperty(String key)` — leitura crua (`this[key]`)
- `void setProperty(String key, Object? value)` — escrita crua (`this[key] = value`), sem efeitos
- `void assign(Map<String, dynamic>? props)` — `Object.assign(this, props)`
- `$set(key, value)` — o `_set` do TS (subclasses sobrescrevem com efeitos colaterais, chamando `super.$set`)
- `set(Object keyOrMap, [value])`, `get(key)`, `toggle(key)`, `$setOptions(map)`, `$setObject(map)`
- `extraProperties` — guarda chaves desconhecidas (propriedades custom do usuário)
- helpers `toDouble`, `toDoubleOrNull`, `toDoubleList`, `toDoubleListOrNull`

**Toda classe que declara campos** sobrescreve ambos com `switch` sobre as **suas** chaves
(nomes do TS, inclusive os com `_`, ex. `'_cacheCanvas'`) e termina com `super`:

```dart
@override
Object? getProperty(String key) {
  switch (key) {
    case 'rx': return rx;
    case 'ry': return ry;
    default: return super.getProperty(key);
  }
}

@override
void setProperty(String key, Object? value) {
  switch (key) {
    case 'rx': rx = toDouble(value); break;
    case 'ry': ry = toDouble(value); break;
    default: super.setProperty(key, value);
  }
}
```

Campos: declare com tipo concreto e **inicializador igual ao default do TS**
(`double rx = 0;`) — o construtor ainda aplica `assign(Klass.ownDefaults)` para que
alterações do usuário em `ownDefaults` funcionem, como no TS.

## 5. Construtores, defaults, (de)serialização

```dart
class Rect extends FabricObject {
  static const String classType = 'Rect';
  @override String get constructorType => classType;

  static List<String> cacheProperties = [...FabricObject.cacheProperties, ...RECT_PROPS];
  @override List<String> get constructorCacheProperties => Rect.cacheProperties;

  static Map<String, dynamic> ownDefaults = rectDefaultValues;   // mutável, como no TS
  static Map<String, dynamic> getDefaults() => {...FabricObject.getDefaults(), ...Rect.ownDefaults};
  @override Map<String, dynamic> constructorGetDefaults() => Rect.getDefaults();

  Rect([Map<String, dynamic>? options]) : super() {
    assign(Rect.ownDefaults);
    setOptions(options);
    $initRxRy();
  }

  static Future<Rect> fromObject(Map<String, dynamic> object, [Map<String, dynamic>? options]) =>
      BaseFabricObject.$fromObject<Rect>(object, options: options, create: (o) => Rect(o));

  static Future<Rect> fromElement(web.Element element, [Map<String, dynamic>? options, Map<String, dynamic>? cssRules]) async { ... }
}
```

- Opções sempre `Map<String, dynamic>` (como o objeto literal JS). Construtores com
  argumento extra seguem o TS: `Path(Object path, [Map<String, dynamic>? options])`,
  `FabricText(String text, [Map<String, dynamic>? options])`,
  `FabricImage(Object element, [Map? options])`, `Polyline(List<XY> points, [Map? options])`,
  `Line([List<double>? points, Map? options])`, `Group([List<FabricObject>? objects, Map? options])`.
- `BaseFabricObject.$fromObject<T>(Map object, {Map? options, String? extraParam,
  T Function(Map<String, dynamic> options)? create,
  T Function(dynamic extra, Map<String, dynamic> options)? createWithExtra})` substitui o
  `static _fromObject` que usa `new this(...)`. Sem `extraParam` usa `create`; com, usa `createWithExtra`.
- Toda subclasse que no TS herda `fromObject` precisa declarar o seu `static fromObject` em Dart
  (estáticos não são herdados e `this` estático não existe).
- `toObject([List<String> propertiesToInclude = const []])` → `Map<String, dynamic>`; chaves idênticas ao JSON do fabric.js.
- Registro: **não** chame `classRegistry.setClass` no arquivo da classe. Todo registro padrão fica em
  `lib/src/register_defaults.dart` (mantido pelo integrador), via
  `FabricClassEntry(type:, fromObject: Klass.fromObject, fromElement: Klass.fromElement, create: Klass.new)`.
  Garanta que `fromObject`/`fromElement`/construtor existam com essas assinaturas.
  `FromElementFn` recebe `web.Element` como 1º parâmetro.
- Uso do registro: `classRegistry.getClass('image').create` / `.fromObject!(obj, opts)`.

## 6. Tipos

| TS | Dart |
|---|---|
| `number` (coordenada/medida/ângulo) | `double` |
| `number` (índice/contador/tamanho inteiro) | `int` |
| `string` / `boolean` | `String` / `bool` |
| união de literais string (`'left' \| 'center'`) | `String` (constantes em `constants.dart`) |
| `TOriginX`/`TOriginY` (`string \| number`) | `Object` (String ou num) |
| `string \| TFiller \| null` (fill/stroke) | `Object?` |
| `TMat2D` | `typedef TMat2D = List<double>;` (6 itens) |
| `XY` | `abstract interface class XY { double get x; double get y; }` — `Point implements XY`. Literais `{x, y}` → `Point(x, y)` |
| tipos objeto-literal (`TBBox`, `TSize`, `Transform`, `TCornerPoint`, ...) | **classe Dart** com campos de mesmo nome (mutáveis), construtor com **parâmetros nomeados** (`required` p/ obrigatórios, nullable p/ `?`). Ex.: `TBBox(left: 0, top: 0, width: 1, height: 1)` |
| `Record<string, any>` / `TOptions<...>` / `Partial<Props>` | `Map<String, dynamic>` |
| `Promise<T>` / `async` | `Future<T>` / `async` ; `Promise.all` → `Future.wait` |
| `AbortSignal` (`Abortable`) | `web.AbortSignal?` (opções em Map: `options?['signal']`) |
| `undefined`/`null` | `null` |
| tuplas `[a, b]` | `List` ou classe/record; prefira classe nomeada se o TS nomeia |
| funções tipadas (`TransformActionHandler`, ...) | `typedef` Dart com mesma assinatura |
| `Error` subclasses | `FabricError` (console.dart) |
| `CanvasRenderingContext2D`, `HTMLCanvasElement`, `HTMLImageElement`, `SVGElement`, `Element`, `Document`, `MouseEvent`, `TouchEvent`, `PointerEvent`, `DragEvent`, `KeyboardEvent`, `Event` | `web.CanvasRenderingContext2D`, `web.HTMLCanvasElement`, ... `TPointerEvent` → `web.Event` |
| `const enum` / objetos de constantes | `const` top-level ou classe com `static const` |
| `instanceof X` | `is X` |
| `typeof v === 'string'` | `v is String` |
| `JSON.stringify/parse` | `dart:convert` `jsonEncode/jsonDecode` |

Cuidado com semântica JS: `!x` em número (0/NaN são falsy), `||` com números/strings vazias,
`==` vs `===`, `parseFloat`, `toFixed`, `Math.round` (JS arredonda .5 para +∞; Dart `round()` afasta de zero),
`%` com negativos (Dart `%` é sempre ≥ 0 — use `remainder()` para imitar JS),
`array[i]` fora do limite (JS `undefined`, Dart lança), divisão por zero, `NaN`.

## 7. Interop web (`package:web` 1.1)

- Strings para APIs JS: `ctx.fillStyle = 'red'.toJS;` / `ctx.strokeStyle = gradient` (CanvasGradient/CanvasPattern já são JSObject).
  `ctx.font = '...'` (String), `ctx.globalCompositeOperation = '...'`.
- `ctx.setLineDash(list.map((e) => e.toJS).toList().toJS)`.
- Criar canvas: `web.document.createElement('canvas') as web.HTMLCanvasElement`;
  contexto: `canvas.getContext('2d') as web.CanvasRenderingContext2D?`.
- Listeners DOM: guarde a referência `JSFunction` para remover depois:
  `late final JSFunction _onMouseDownJs = ((web.Event e) => $onMouseDown(e)).toJS;`
  `el.addEventListener('mousedown', _onMouseDownJs);`
- `requestAnimationFrame((num t) {...}.toJS)`; `web.window.devicePixelRatio`.
- Imagens: `web.HTMLImageElement()`, `onload`/`onerror` → `Completer`.
- Tipos que podem não existir no `package:web` 1.1: use `JSObject` + extension types com `@JS()` locais.
- Verificação de tipo de objetos JS: `obj.isA<web.HTMLCanvasElement>()` (Dart 3.6? se indisponível use `instanceOfString`).

## 8. Eventos

`Observable` (já pronto): `on(name, handler)`, `once`, `off`, `fire(name, [Map|FabricEvent])`.
Handlers recebem `FabricEvent` (embrulha o mesmo `Map` → mutações visíveis, como no JS).
Para disparar: `fire('modified', {'target': this, 'e': e})`. Chaves = nomes do TS.
`EventTypeDefs.ts` → `event_type_defs.dart` (classe `Transform`, typedefs de handlers, constantes de nomes).

## 9. Mixins / herança

- `applyMixins(FabricObject, [FabricObjectSVGExportMixin])` → `mixin FabricObjectSVGExportMixin on InteractiveFabricObject`
  e `class FabricObject extends InteractiveFabricObject with FabricObjectSVGExportMixin`.
- `applyMixins(FabricText, [TextSVGExportMixin])` → `mixin TextSVGExportMixin on FabricObject` (sobrescreve SVG) e
  `class FabricText extends StyledText with TextSVGExportMixin`.
- `createCollectionMixin(Base)` → `mixin Collection on CommonMethods` (membros abstratos para os hooks
  `$onObjectAdded`, `$onObjectRemoved`, `$onStackOrderChanged`); `StaticCanvas extends CommonMethods with Collection`,
  `Group extends FabricObject with Collection`.
- Cadeia IText: `IText extends ITextClickBehavior extends ITextKeyBehavior extends ITextBehavior extends FabricText` (classes, como no TS).
- `Object.assign(X.prototype, {...})` (canvas_gestures) → não portar se não for usado pelo core; documente.

## 10. Ambiente

Só navegador. `env/index.dart` expõe `getEnv()`, `getFabricDocument()` (`web.document`),
`getFabricWindow()` (`web.window`), `getDevicePixelRatio()`, `setEnv`, com fábrica padrão de navegador
(equivalente a `packages/browser`).

## 11. Regras de trabalho para os subagentes

1. Escreva **somente** nos arquivos da sua área (tabela abaixo). Não crie stubs em áreas alheias.
2. Antes de usar algo de outra área, leia o TS correspondente e use o nome/assinatura que resulta deste guia.
   Se a área já existir em Dart, leia o `.dart` real e use-o.
3. Valide com `dart analyze lib/src/<sua área>`; erros causados **apenas** por arquivos ainda inexistentes de outras
   áreas são esperados. Erros na sua área: corrija.
4. Não deixe `UnimplementedError`/TODO onde o TS tem lógica — porte tudo. Se algo for genuinamente impossível no
   navegador via `package:web`, documente com `// PORT NOTE:`.
5. Testes: porte os `*.spec.ts`/`*.test.ts` relevantes e não-triviais da sua área para `test/<mesmo caminho>_test.dart`
   (`package:test`); rodam com `dart test -p chrome`. Priorize lógica pura (matemática, parsing, serialização).
6. Relatório final: arquivos criados, desvios do TS, suposições sobre APIs de outras áreas, pendências.

### Áreas (ownership)

| Área | Agente | Conteúdo TS |
|---|---|---|
| A | fundação | `constants`, `config`, `typedefs`, `Point`, `Intersection`, `cache`, `env/**`, `color/**`, `util/**` (exceto `util/path/**` e `console.ts` pronto) |
| B | path/svg/pintura | `util/path/**`, `parser/**`, `gradient/**`, `Pattern/**`, `Shadow.ts` |
| C | objeto base | `shapes/Object/**`, `Collection.ts` |
| D | controles/layout | `controls/**`, `LayoutManager/**`, `shapes/Group.ts`, `shapes/ActiveSelection.ts`, `EventTypeDefs.ts` |
| E | formas/pincéis | `shapes/{Rect,Circle,Ellipse,Line,Triangle,Polyline,Polygon,Path,Image}.ts`, `brushes/**` |
| F | texto | `shapes/Text/**`, `shapes/IText/**`, `shapes/Textbox.ts` |
| G | canvas | `canvas/**` (exceto fixtures) |
| H | filtros | `filters/**` |
| integrador | — | `lib/fabric_dart.dart`, `lib/src/register_defaults.dart`, `observable`, `common_methods`, `class_registry`, `web/`, integração final |

## 12. Tabela de mapeamento

| TS (`packages/core/src/`) | Dart |
|---|---|
| brushes/BaseBrush.ts | lib/src/brushes/base_brush.dart |
| brushes/CircleBrush.ts | lib/src/brushes/circle_brush.dart |
| brushes/PatternBrush.ts | lib/src/brushes/pattern_brush.dart |
| brushes/PencilBrush.ts | lib/src/brushes/pencil_brush.dart |
| brushes/SprayBrush.ts | lib/src/brushes/spray_brush.dart |
| brushes/typedefs.ts | lib/src/brushes/typedefs.dart |
| cache.ts | lib/src/cache.dart |
| canvas/Canvas.ts | lib/src/canvas/canvas.dart |
| canvas/canvas_gestures.mixin.ts | lib/src/canvas/canvas_gestures_mixin.dart |
| canvas/CanvasOptions.ts | lib/src/canvas/canvas_options.dart |
| canvas/DOMManagers/CanvasDOMManager.ts | lib/src/canvas/dom_managers/canvas_dom_manager.dart |
| canvas/DOMManagers/StaticCanvasDOMManager.ts | lib/src/canvas/dom_managers/static_canvas_dom_manager.dart |
| canvas/DOMManagers/util.ts | lib/src/canvas/dom_managers/util.dart |
| canvas/SelectableCanvas.ts | lib/src/canvas/selectable_canvas.dart |
| canvas/StaticCanvas.ts | lib/src/canvas/static_canvas.dart |
| canvas/StaticCanvasOptions.ts | lib/src/canvas/static_canvas_options.dart |
| canvas/TextEditingManager.ts | lib/src/canvas/text_editing_manager.dart |
| ClassRegistry.ts | lib/src/class_registry.dart |
| Collection.ts | lib/src/collection.dart |
| color/Color.ts | lib/src/color/color.dart |
| color/color_map.ts | lib/src/color/color_map.dart |
| color/constants.ts | lib/src/color/constants.dart |
| color/typedefs.ts | lib/src/color/typedefs.dart |
| color/util.ts | lib/src/color/util.dart |
| CommonMethods.ts | lib/src/common_methods.dart |
| config.ts | lib/src/config.dart |
| constants.ts | lib/src/constants.dart |
| controls/changeWidth.ts | lib/src/controls/change_width.dart |
| controls/commonControls.ts | lib/src/controls/common_controls.dart |
| controls/Control.ts | lib/src/controls/control.dart |
| controls/controlRendering.ts | lib/src/controls/control_rendering.dart |
| controls/drag.ts | lib/src/controls/drag.dart |
| controls/fireEvent.ts | lib/src/controls/fire_event.dart |
| controls/index.ts | lib/src/controls/index.dart |
| controls/pathControl.ts | lib/src/controls/path_control.dart |
| controls/polyControl.ts | lib/src/controls/poly_control.dart |
| controls/rotate.ts | lib/src/controls/rotate.dart |
| controls/scale.ts | lib/src/controls/scale.dart |
| controls/scaleSkew.ts | lib/src/controls/scale_skew.dart |
| controls/skew.ts | lib/src/controls/skew.dart |
| controls/util.ts | lib/src/controls/util.dart |
| controls/wrapWithFireEvent.ts | lib/src/controls/wrap_with_fire_event.dart |
| controls/wrapWithFixedAnchor.ts | lib/src/controls/wrap_with_fixed_anchor.dart |
| env/index.ts | lib/src/env/index.dart |
| env/types.ts | lib/src/env/types.dart |
| EventTypeDefs.ts | lib/src/event_type_defs.dart |
| filters/BaseFilter.ts | lib/src/filters/base_filter.dart |
| filters/BlendColor.ts | lib/src/filters/blend_color.dart |
| filters/BlendImage.ts | lib/src/filters/blend_image.dart |
| filters/Blur.ts | lib/src/filters/blur.dart |
| filters/Boilerplate.ts | lib/src/filters/boilerplate.dart |
| filters/Brightness.ts | lib/src/filters/brightness.dart |
| filters/Canvas2dFilterBackend.ts | lib/src/filters/canvas2d_filter_backend.dart |
| filters/ColorMatrix.ts | lib/src/filters/color_matrix.dart |
| filters/ColorMatrixFilters.ts | lib/src/filters/color_matrix_filters.dart |
| filters/Composed.ts | lib/src/filters/composed.dart |
| filters/Contrast.ts | lib/src/filters/contrast.dart |
| filters/Convolute.ts | lib/src/filters/convolute.dart |
| filters/FilterBackend.ts | lib/src/filters/filter_backend.dart |
| filters/filters.ts | lib/src/filters/filters.dart |
| filters/Gamma.ts | lib/src/filters/gamma.dart |
| filters/GLProbes/GLProbe.ts | lib/src/filters/gl_probes/gl_probe.dart |
| filters/GLProbes/WebGLProbe.ts | lib/src/filters/gl_probes/web_gl_probe.dart |
| filters/Grayscale.ts | lib/src/filters/grayscale.dart |
| filters/HueRotation.ts | lib/src/filters/hue_rotation.dart |
| filters/index.ts | lib/src/filters/index.dart |
| filters/Invert.ts | lib/src/filters/invert.dart |
| filters/Noise.ts | lib/src/filters/noise.dart |
| filters/Pixelate.ts | lib/src/filters/pixelate.dart |
| filters/RemoveColor.ts | lib/src/filters/remove_color.dart |
| filters/Resize.ts | lib/src/filters/resize.dart |
| filters/Saturation.ts | lib/src/filters/saturation.dart |
| filters/shaders/baseFilter.ts | lib/src/filters/shaders/base_filter.dart |
| filters/shaders/blendColor.ts | lib/src/filters/shaders/blend_color.dart |
| filters/shaders/blendImage.ts | lib/src/filters/shaders/blend_image.dart |
| filters/shaders/blur.ts | lib/src/filters/shaders/blur.dart |
| filters/shaders/brightness.ts | lib/src/filters/shaders/brightness.dart |
| filters/shaders/colorMatrix.ts | lib/src/filters/shaders/color_matrix.dart |
| filters/shaders/constrast.ts | lib/src/filters/shaders/constrast.dart |
| filters/shaders/convolute.ts | lib/src/filters/shaders/convolute.dart |
| filters/shaders/gamma.ts | lib/src/filters/shaders/gamma.dart |
| filters/shaders/grayscale.ts | lib/src/filters/shaders/grayscale.dart |
| filters/shaders/invert.ts | lib/src/filters/shaders/invert.dart |
| filters/shaders/noise.ts | lib/src/filters/shaders/noise.dart |
| filters/shaders/pixelate.ts | lib/src/filters/shaders/pixelate.dart |
| filters/shaders/removeColor.ts | lib/src/filters/shaders/remove_color.dart |
| filters/shaders/saturation.ts | lib/src/filters/shaders/saturation.dart |
| filters/shaders/vibrance.ts | lib/src/filters/shaders/vibrance.dart |
| filters/typedefs.ts | lib/src/filters/typedefs.dart |
| filters/utils.ts | lib/src/filters/utils.dart |
| filters/Vibrance.ts | lib/src/filters/vibrance.dart |
| filters/WebGLFilterBackend.ts | lib/src/filters/web_gl_filter_backend.dart |
| gradient/constants.ts | lib/src/gradient/constants.dart |
| gradient/Gradient.ts | lib/src/gradient/gradient.dart |
| gradient/index.ts | lib/src/gradient/index.dart |
| gradient/parser/misc.ts | lib/src/gradient/parser/misc.dart |
| gradient/parser/parseColorStops.ts | lib/src/gradient/parser/parse_color_stops.dart |
| gradient/parser/parseCoords.ts | lib/src/gradient/parser/parse_coords.dart |
| gradient/typedefs.ts | lib/src/gradient/typedefs.dart |
| index.ts | lib/src/index.dart |
| Intersection.ts | lib/src/intersection.dart |
| LayoutManager/ActiveSelectionLayoutManager.ts | lib/src/layout_manager/active_selection_layout_manager.dart |
| LayoutManager/constants.ts | lib/src/layout_manager/constants.dart |
| LayoutManager/index.ts | lib/src/layout_manager/index.dart |
| LayoutManager/LayoutManager.ts | lib/src/layout_manager/layout_manager.dart |
| LayoutManager/LayoutStrategies/ClipPathLayout.ts | lib/src/layout_manager/layout_strategies/clip_path_layout.dart |
| LayoutManager/LayoutStrategies/FitContentLayout.ts | lib/src/layout_manager/layout_strategies/fit_content_layout.dart |
| LayoutManager/LayoutStrategies/FixedLayout.ts | lib/src/layout_manager/layout_strategies/fixed_layout.dart |
| LayoutManager/LayoutStrategies/LayoutStrategy.ts | lib/src/layout_manager/layout_strategies/layout_strategy.dart |
| LayoutManager/LayoutStrategies/utils.ts | lib/src/layout_manager/layout_strategies/utils.dart |
| LayoutManager/types.ts | lib/src/layout_manager/types.dart |
| mixins/eraser_brush.mixin.ts | lib/src/mixins/eraser_brush_mixin.dart |
| Observable.ts | lib/src/observable.dart |
| parser/applyViewboxTransform.ts | lib/src/parser/apply_viewbox_transform.dart |
| parser/attributes.ts | lib/src/parser/attributes.dart |
| parser/constants.ts | lib/src/parser/constants.dart |
| parser/doesSomeParentMatch.ts | lib/src/parser/does_some_parent_match.dart |
| parser/elementMatchesRule.ts | lib/src/parser/element_matches_rule.dart |
| parser/elements_parser.ts | lib/src/parser/elements_parser.dart |
| parser/getCSSRules.ts | lib/src/parser/get_css_rules.dart |
| parser/getGlobalStylesForElement.ts | lib/src/parser/get_global_styles_for_element.dart |
| parser/getGradientDefs.ts | lib/src/parser/get_gradient_defs.dart |
| parser/getMultipleNodes.ts | lib/src/parser/get_multiple_nodes.dart |
| parser/getSvgRegex.ts | lib/src/parser/get_svg_regex.dart |
| parser/getTagName.ts | lib/src/parser/get_tag_name.dart |
| parser/hasInvalidAncestor.ts | lib/src/parser/has_invalid_ancestor.dart |
| parser/loadSVGFromString.ts | lib/src/parser/load_svg_from_string.dart |
| parser/loadSVGFromURL.ts | lib/src/parser/load_svg_from_url.dart |
| parser/normalizeAttr.ts | lib/src/parser/normalize_attr.dart |
| parser/normalizeValue.ts | lib/src/parser/normalize_value.dart |
| parser/parseAttributes.ts | lib/src/parser/parse_attributes.dart |
| parser/parseFontDeclaration.ts | lib/src/parser/parse_font_declaration.dart |
| parser/parsePointsAttribute.ts | lib/src/parser/parse_points_attribute.dart |
| parser/parseStyleAttribute.ts | lib/src/parser/parse_style_attribute.dart |
| parser/parseStyleObject.ts | lib/src/parser/parse_style_object.dart |
| parser/parseStyleString.ts | lib/src/parser/parse_style_string.dart |
| parser/parseSVGDocument.ts | lib/src/parser/parse_svg_document.dart |
| parser/parseTransformAttribute.ts | lib/src/parser/parse_transform_attribute.dart |
| parser/parseUseDirectives.ts | lib/src/parser/parse_use_directives.dart |
| parser/percent.ts | lib/src/parser/percent.dart |
| parser/recursivelyParseGradientsXlink.ts | lib/src/parser/recursively_parse_gradients_xlink.dart |
| parser/selectorMatches.ts | lib/src/parser/selector_matches.dart |
| parser/setStrokeFillOpacity.ts | lib/src/parser/set_stroke_fill_opacity.dart |
| parser/typedefs.ts | lib/src/parser/typedefs.dart |
| Pattern/index.ts | lib/src/pattern/index.dart |
| Pattern/Pattern.ts | lib/src/pattern/pattern.dart |
| Pattern/types.ts | lib/src/pattern/types.dart |
| Point.ts | lib/src/point.dart |
| Shadow.ts | lib/src/shadow.dart |
| shapes/ActiveSelection.ts | lib/src/shapes/active_selection.dart |
| shapes/Circle.ts | lib/src/shapes/circle.dart |
| shapes/Ellipse.ts | lib/src/shapes/ellipse.dart |
| shapes/Group.ts | lib/src/shapes/group.dart |
| shapes/Image.ts | lib/src/shapes/image.dart |
| shapes/IText/constants.ts | lib/src/shapes/i_text/constants.dart |
| shapes/IText/DraggableTextDelegate.ts | lib/src/shapes/i_text/draggable_text_delegate.dart |
| shapes/IText/IText.ts | lib/src/shapes/i_text/i_text.dart |
| shapes/IText/ITextBehavior.ts | lib/src/shapes/i_text/i_text_behavior.dart |
| shapes/IText/ITextClickBehavior.ts | lib/src/shapes/i_text/i_text_click_behavior.dart |
| shapes/IText/ITextKeyBehavior.ts | lib/src/shapes/i_text/i_text_key_behavior.dart |
| shapes/Line.ts | lib/src/shapes/line.dart |
| shapes/Object/defaultValues.ts | lib/src/shapes/object/default_values.dart |
| shapes/Object/FabricObject.ts | lib/src/shapes/object/fabric_object.dart |
| shapes/Object/FabricObjectSVGExportMixin.ts | lib/src/shapes/object/fabric_object_svg_export_mixin.dart |
| shapes/Object/InteractiveObject.ts | lib/src/shapes/object/interactive_object.dart |
| shapes/Object/Object.ts | lib/src/shapes/object/object.dart |
| shapes/Object/ObjectGeometry.ts | lib/src/shapes/object/object_geometry.dart |
| shapes/Object/types/BaseProps.ts | lib/src/shapes/object/types/base_props.dart |
| shapes/Object/types/BorderProps.ts | lib/src/shapes/object/types/border_props.dart |
| shapes/Object/types/ControlProps.ts | lib/src/shapes/object/types/control_props.dart |
| shapes/Object/types/FabricObjectProps.ts | lib/src/shapes/object/types/fabric_object_props.dart |
| shapes/Object/types/FillStrokeProps.ts | lib/src/shapes/object/types/fill_stroke_props.dart |
| shapes/Object/types/index.ts | lib/src/shapes/object/types/index.dart |
| shapes/Object/types/LockInteractionProps.ts | lib/src/shapes/object/types/lock_interaction_props.dart |
| shapes/Object/types/ObjectProps.ts | lib/src/shapes/object/types/object_props.dart |
| shapes/Object/types/ObjectTransformProps.ts | lib/src/shapes/object/types/object_transform_props.dart |
| shapes/Object/types/SerializedObjectProps.ts | lib/src/shapes/object/types/serialized_object_props.dart |
| shapes/Path.ts | lib/src/shapes/path.dart |
| shapes/Polygon.ts | lib/src/shapes/polygon.dart |
| shapes/Polyline.ts | lib/src/shapes/polyline.dart |
| shapes/Rect.ts | lib/src/shapes/rect.dart |
| shapes/Text/constants.ts | lib/src/shapes/text/constants.dart |
| shapes/Text/StyledText.ts | lib/src/shapes/text/styled_text.dart |
| shapes/Text/Text.ts | lib/src/shapes/text/text.dart |
| shapes/Text/TextSVGExportMixin.ts | lib/src/shapes/text/text_svg_export_mixin.dart |
| shapes/Textbox.ts | lib/src/shapes/textbox.dart |
| shapes/Triangle.ts | lib/src/shapes/triangle.dart |
| typedefs.ts | lib/src/typedefs.dart |
| util/animation/animate.ts | lib/src/util/animation/animate.dart |
| util/animation/AnimationBase.ts | lib/src/util/animation/animation_base.dart |
| util/animation/AnimationFrameProvider.ts | lib/src/util/animation/animation_frame_provider.dart |
| util/animation/AnimationRegistry.ts | lib/src/util/animation/animation_registry.dart |
| util/animation/ArrayAnimation.ts | lib/src/util/animation/array_animation.dart |
| util/animation/ColorAnimation.ts | lib/src/util/animation/color_animation.dart |
| util/animation/easing.ts | lib/src/util/animation/easing.dart |
| util/animation/index.ts | lib/src/util/animation/index.dart |
| util/animation/types.ts | lib/src/util/animation/types.dart |
| util/animation/ValueAnimation.ts | lib/src/util/animation/value_animation.dart |
| util/applyMixins.ts | lib/src/util/apply_mixins.dart |
| util/dom_event.ts | lib/src/util/dom_event.dart |
| util/dom_misc.ts | lib/src/util/dom_misc.dart |
| util/index.ts | lib/src/util/index.dart |
| util/internals/applyCanvasTransform.ts | lib/src/util/internals/apply_canvas_transform.dart |
| util/internals/cleanupSvgAttribute.ts | lib/src/util/internals/cleanup_svg_attribute.dart |
| util/internals/cloneStyles.ts | lib/src/util/internals/clone_styles.dart |
| util/internals/console.ts | lib/src/util/internals/console.dart |
| util/internals/dom_style.ts | lib/src/util/internals/dom_style.dart |
| util/internals/findRight.ts | lib/src/util/internals/find_right.dart |
| util/internals/getRandomInt.ts | lib/src/util/internals/get_random_int.dart |
| util/internals/ifNaN.ts | lib/src/util/internals/if_na_n.dart |
| util/internals/normalizeWhiteSpace.ts | lib/src/util/internals/normalize_white_space.dart |
| util/internals/removeFromArray.ts | lib/src/util/internals/remove_from_array.dart |
| util/internals/svgExportCheck.ts | lib/src/util/internals/svg_export_check.dart |
| util/internals/uid.ts | lib/src/util/internals/uid.dart |
| util/lang_string.ts | lib/src/util/lang_string.dart |
| util/misc/boundingBoxFromPoints.ts | lib/src/util/misc/bounding_box_from_points.dart |
| util/misc/capValue.ts | lib/src/util/misc/cap_value.dart |
| util/misc/cos.ts | lib/src/util/misc/cos.dart |
| util/misc/dom.ts | lib/src/util/misc/dom.dart |
| util/misc/findScaleTo.ts | lib/src/util/misc/find_scale_to.dart |
| util/misc/groupSVGElements.ts | lib/src/util/misc/group_svg_elements.dart |
| util/misc/isTransparent.ts | lib/src/util/misc/is_transparent.dart |
| util/misc/matrix.ts | lib/src/util/misc/matrix.dart |
| util/misc/mergeClipPaths.ts | lib/src/util/misc/merge_clip_paths.dart |
| util/misc/objectEnlive.ts | lib/src/util/misc/object_enlive.dart |
| util/misc/objectTransforms.ts | lib/src/util/misc/object_transforms.dart |
| util/misc/pick.ts | lib/src/util/misc/pick.dart |
| util/misc/planeChange.ts | lib/src/util/misc/plane_change.dart |
| util/misc/projectStroke/index.ts | lib/src/util/misc/project_stroke/index.dart |
| util/misc/projectStroke/StrokeLineCapProjections.ts | lib/src/util/misc/project_stroke/stroke_line_cap_projections.dart |
| util/misc/projectStroke/StrokeLineJoinProjections.ts | lib/src/util/misc/project_stroke/stroke_line_join_projections.dart |
| util/misc/projectStroke/StrokeProjectionsBase.ts | lib/src/util/misc/project_stroke/stroke_projections_base.dart |
| util/misc/projectStroke/types.ts | lib/src/util/misc/project_stroke/types.dart |
| util/misc/radiansDegreesConversion.ts | lib/src/util/misc/radians_degrees_conversion.dart |
| util/misc/resolveOrigin.ts | lib/src/util/misc/resolve_origin.dart |
| util/misc/sin.ts | lib/src/util/misc/sin.dart |
| util/misc/svgExport.ts | lib/src/util/misc/svg_export.dart |
| util/misc/svgParsing.ts | lib/src/util/misc/svg_parsing.dart |
| util/misc/textStyles.ts | lib/src/util/misc/text_styles.dart |
| util/misc/toFixed.ts | lib/src/util/misc/to_fixed.dart |
| util/misc/vectors.ts | lib/src/util/misc/vectors.dart |
| util/path/index.ts | lib/src/util/path/index.dart |
| util/path/regex.ts | lib/src/util/path/regex.dart |
| util/path/typechecks.ts | lib/src/util/path/typechecks.dart |
| util/path/typedefs.ts | lib/src/util/path/typedefs.dart |
| util/transform_matrix_removal.ts | lib/src/util/transform_matrix_removal.dart |
| util/typeAssertions.ts | lib/src/util/type_assertions.dart |
