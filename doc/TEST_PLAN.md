# Plano de testes — port dos specs do fabric.js

Fonte: `referencies/fabric.js/packages/core/src/**/*.spec.ts|*.test.ts` (vitest, 108 arquivos, ~39 mil linhas)
+ snapshots `__snapshots__/*.snap` (16 arquivos) + helpers `test/utils.ts`, `vitest.extend.ts`.

Regras:
- 1 spec TS → 1 arquivo `test/<caminho em snake_case>_test.dart` (tabela abaixo), `package:test`,
  executado com `dart test -p chrome`. Mesmos `describe`→`group`, `it`→`test`, mesmos nomes de casos,
  mesmas asserções. Não pule casos: se um caso for genuinamente inaplicável (API exclusiva de Node/jsdom),
  mantenha-o com `skip: 'motivo'`.
- Snapshots (`toMatchSnapshot`, `toMatchObjectSnapshot`, `toMatchSVGSnapshot`): copie o valor esperado do
  `.snap` correspondente para o teste Dart como valor literal (Map/String) e compare com os helpers de
  `test/support/matchers.dart` (`objectSnapshot`, `sanitizeSVG`, `roundedNumbers`).
- Helpers comuns: `test/support/utils.dart` (port de `test/utils.ts`) e `test/support/matchers.dart`
  (port de `vitest.extend.ts`). Fixtures em `test/fixtures/` e `test/visual/assets/`.
- `vi.fn()`/`vi.spyOn` → contadores/closures manuais (não há mockito; não adicionar dependências).
- Falha de teste = bug do port até prova em contrário: corrija a lib (comparando com o TS), não o teste.

| Linhas | Spec TS | Teste Dart |
|---:|---|---|
| 51 | brushes/BaseBrush.spec.ts | test/brushes/base_brush_test.dart |
| 13 | brushes/CircleBrush.test.ts | test/brushes/circle_brush_test.dart |
| 275 | brushes/PencilBrush.spec.ts | test/brushes/pencil_brush_test.dart |
| 46 | brushes/SprayBrush.spec.ts | test/brushes/spray_brush_test.dart |
| 75 | cache.spec.ts | test/cache_test.dart |
| 937 | canvas/__tests__/eventData.test.ts | test/canvas/__tests__/event_data_test.dart |
| 62 | canvas/__tests__/SelectableCanvas.spec.ts | test/canvas/__tests__/selectable_canvas_test.dart |
| 2684 | canvas/Canvas.spec.ts | test/canvas/canvas_test.dart |
| 613 | canvas/Canvas-dispose.spec.ts | test/canvas/canvas_dispose_test.dart |
| 1940 | canvas/Canvas-events.spec.ts | test/canvas/canvas_events_test.dart |
| 28 | canvas/DOMManagers/util.spec.ts | test/canvas/dom_managers/util_test.dart |
| 585 | canvas/SelectableCanvas.spec.ts | test/canvas/selectable_canvas_test.dart |
| 2442 | canvas/StaticCanvas.spec.ts | test/canvas/static_canvas_test.dart |
| 90 | ClassRegistry.spec.ts | test/class_registry_test.dart |
| 463 | Collection.spec.ts | test/collection_test.dart |
| 117 | color/Color.fuzz.spec.ts | test/color/color_fuzz_test.dart |
| 329 | color/color.test.ts | test/color/color_test.dart |
| 36 | CommonMethods.spec.ts | test/common_methods_test.dart |
| 147 | controls/changeHeight.spec.ts | test/controls/change_height_test.dart |
| 147 | controls/changeWidth.test.ts | test/controls/change_width_test.dart |
| 172 | controls/Control.spec.ts | test/controls/control_test.dart |
| 64 | controls/Control-cursor.spec.ts | test/controls/control_cursor_test.dart |
| 308 | controls/Control-handlers.spec.ts | test/controls/control_handlers_test.dart |
| 77 | controls/pathControl.spec.ts | test/controls/path_control_test.dart |
| 53 | controls/polyControl.spec.ts | test/controls/poly_control_test.dart |
| 137 | controls/scale.test.ts | test/controls/scale_test.dart |
| 124 | controls/wrapWithFixedAnchor.spec.ts | test/controls/wrap_with_fixed_anchor_test.dart |
| 91 | env/env.spec.ts | test/env/env_test.dart |
| 16 | filters/BaseFilter.spec.ts | test/filters/base_filter_test.dart |
| 39 | filters/ColorMatrix.spec.ts | test/filters/color_matrix_test.dart |
| 57 | filters/WebGLFilterBackend.spec.ts | test/filters/web_gl_filter_backend_test.dart |
| 847 | gradient/Gradient.spec.ts | test/gradient/gradient_test.dart |
| 143 | Intersection.fuzz.spec.ts | test/intersection_fuzz_test.dart |
| 753 | Intersection.spec.ts | test/intersection_test.dart |
| 201 | LayoutManager/ActiveSelectionLayoutManager.spec.ts | test/layout_manager/active_selection_layout_manager_test.dart |
| 890 | LayoutManager/LayoutManager.spec.ts | test/layout_manager/layout_manager_test.dart |
| 449 | Observable.spec.ts | test/observable_test.dart |
| 346 | parser/applyViewboxTransform.spec.ts | test/parser/apply_viewbox_transform_test.dart |
| 36 | parser/constants.spec.ts | test/parser/constants_test.dart |
| 138 | parser/elements_parser.spec.ts | test/parser/elements_parser_test.dart |
| 51 | parser/getCSSRules.spec.ts | test/parser/get_css_rules_test.dart |
| 75 | parser/loadSVGFromString.test.ts | test/parser/load_svg_from_string_test.dart |
| 795 | parser/parser.spec.ts | test/parser/parser_test.dart |
| 139 | parser/parseTransformAttribute.fuzz.spec.ts | test/parser/parse_transform_attribute_fuzz_test.dart |
| 115 | parser/parseUseDirectives.test.ts | test/parser/parse_use_directives_test.dart |
| 206 | Pattern/Pattern.spec.ts | test/pattern/pattern_test.dart |
| 573 | Point.spec.ts | test/point_test.dart |
| 274 | Shadow.spec.ts | test/shadow_test.dart |
| 374 | shapes/ActiveSelection.spec.ts | test/shapes/active_selection_test.dart |
| 265 | shapes/Circle.spec.ts | test/shapes/circle_test.dart |
| 225 | shapes/Ellipse.spec.ts | test/shapes/ellipse_test.dart |
| 1780 | shapes/Group.spec.ts | test/shapes/group_test.dart |
| 1056 | shapes/Image.spec.ts | test/shapes/image_test.dart |
| 1944 | shapes/Image-filters.spec.ts | test/shapes/image_filters_test.dart |
| 1228 | shapes/IText/IText.test.ts | test/shapes/i_text/i_text_test.dart |
| 295 | shapes/IText/ITextBehavior.test.ts | test/shapes/i_text/i_text_behavior_test.dart |
| 478 | shapes/IText/IText-click-behavior.spec.ts | test/shapes/i_text/i_text_click_behavior_test.dart |
| 387 | shapes/IText/ITextKeyBehavior.test.ts | test/shapes/i_text/i_text_key_behavior_test.dart |
| 159 | shapes/Line.spec.ts | test/shapes/line_test.dart |
| 19 | shapes/Object/FabricObject.spec.ts | test/shapes/object/fabric_object_test.dart |
| 70 | shapes/Object/InteractiveObject.spec.ts | test/shapes/object/interactive_object_test.dart |
| 1890 | shapes/Object/Object.spec.ts | test/shapes/object/object_test.dart |
| 197 | shapes/Object/Object-clip-path.spec.ts | test/shapes/object/object_clip_path_test.dart |
| 1173 | shapes/Object/ObjectGeometry.spec.ts | test/shapes/object/object_geometry_test.dart |
| 952 | shapes/Object/Object-interactivity.spec.ts | test/shapes/object/object_interactivity_test.dart |
| 469 | shapes/Object/ObjectOrigin.spec.ts | test/shapes/object/object_origin_test.dart |
| 61 | shapes/Object/ObjectSerialization.spec.ts | test/shapes/object/object_serialization_test.dart |
| 140 | shapes/Object/objectSvgExport.spec.ts | test/shapes/object/object_svg_export_test.dart |
| 369 | shapes/Object/StackedObject.spec.ts | test/shapes/object/stacked_object_test.dart |
| 616 | shapes/Path.spec.ts | test/shapes/path_test.dart |
| 507 | shapes/Polygon.spec.ts | test/shapes/polygon_test.dart |
| 350 | shapes/Polyline.spec.ts | test/shapes/polyline_test.dart |
| 259 | shapes/Rect.spec.ts | test/shapes/rect_test.dart |
| 61 | shapes/Text/StyledText.spec.ts | test/shapes/text/styled_text_test.dart |
| 1443 | shapes/Text/Text.spec.ts | test/shapes/text/text_test.dart |
| 152 | shapes/Text/TextSVGExportMixin.spec.ts | test/shapes/text/text_svg_export_mixin_test.dart |
| 986 | shapes/Textbox.spec.ts | test/shapes/textbox_test.dart |
| 536 | util/animation/animations.spec.ts | test/util/animation/animations_test.dart |
| 23 | util/dom_event.spec.ts | test/util/dom_event_test.dart |
| 24 | util/index.spec.ts | test/util/index_test.dart |
| 17 | util/internals/cleanupSvgAttribute.test.ts | test/util/internals/cleanup_svg_attribute_test.dart |
| 49 | util/internals/cloneStyles.spec.ts | test/util/internals/clone_styles_test.dart |
| 17 | util/internals/dom_style.spec.ts | test/util/internals/dom_style_test.dart |
| 49 | util/internals/getRandomInt.test.ts | test/util/internals/get_random_int_test.dart |
| 30 | util/internals/removeFromArray.spec.ts | test/util/internals/remove_from_array_test.dart |
| 51 | util/lang_string.spec.ts | test/util/lang_string_test.dart |
| 25 | util/misc/boundingBoxFromPoints.spec.ts | test/util/misc/bounding_box_from_points_test.dart |
| 22 | util/misc/capValue.spec.ts | test/util/misc/cap_value_test.dart |
| 12 | util/misc/cos.spec.ts | test/util/misc/cos_test.dart |
| 75 | util/misc/dom.spec.ts | test/util/misc/dom_test.dart |
| 68 | util/misc/findScaleTo.spec.ts | test/util/misc/find_scale_to_test.dart |
| 41 | util/misc/groupSVGElements.spec.ts | test/util/misc/group_svg_elements_test.dart |
| 72 | util/misc/matrix.fuzz.spec.ts | test/util/misc/matrix_fuzz_test.dart |
| 251 | util/misc/matrix.spec.ts | test/util/misc/matrix_test.dart |
| 114 | util/misc/mergeClipPaths.spec.ts | test/util/misc/merge_clip_paths_test.dart |
| 182 | util/misc/objectEnlive.spec.ts | test/util/misc/object_enlive_test.dart |
| 67 | util/misc/objectTransforms.spec.ts | test/util/misc/object_transforms_test.dart |
| 46 | util/misc/pick.spec.ts | test/util/misc/pick_test.dart |
| 102 | util/misc/planeChange.spec.ts | test/util/misc/plane_change_test.dart |
| 27 | util/misc/radiansDegreesConversion.spec.ts | test/util/misc/radians_degrees_conversion_test.dart |
| 103 | util/misc/svgParsing.spec.ts | test/util/misc/svg_parsing_test.dart |
| 101 | util/misc/textStyles.fuzz.spec.ts | test/util/misc/text_styles_fuzz_test.dart |
| 26 | util/misc/toFixed.spec.ts | test/util/misc/to_fixed_test.dart |
| 136 | util/misc/vectors.spec.ts | test/util/misc/vectors_test.dart |
| 147 | util/path/getBoundsOfCurve.fuzz.spec.ts | test/util/path/get_bounds_of_curve_fuzz_test.dart |
| 175 | util/path/index.fuzz.spec.ts | test/util/path/index_fuzz_test.dart |
| 202 | util/path/index.spec.ts | test/util/path/index_test.dart |
| 127 | util/typeAssertions.spec.ts | test/util/type_assertions_test.dart |

## Instruções para os subagentes da fase de testes

1. Para cada spec do seu lote: leia o TS inteiro (e o `__snapshots__/<Spec>.snap` se houver) e crie/complete o
   arquivo Dart mapeado acima. **Todos** os `it`/`test` e **todas** as linhas de `it.each`/`describe.each` devem
   existir em Dart, com o mesmo nome (para `each`, gere um `test` por linha com o nome interpolado).
2. Arquivos de teste já existentes (escritos na fase de port) devem ser reaproveitados: mova o conteúdo para o
   caminho mapeado e complete o que falta. Arquivos agregados fora do mapeamento que pertencem ao seu lote devem ser
   desmembrados nos arquivos mapeados e então apagados.
3. Rode `dart test -p chrome <seus arquivos>`. Teste falhando = provável bug do port:
   - compare a implementação Dart com o TS original e corrija a **biblioteca** (`lib/`), não o teste;
   - edições em `lib/` devem ser **mínimas e cirúrgicas** (ferramenta Edit, nunca reescrever o arquivo inteiro),
     pois outros 8 agentes editam `lib/` ao mesmo tempo: **releia o trecho imediatamente antes de editar**;
   - após editar `lib/`, rode `dart analyze lib` e só prossiga com 0 erros;
   - mantenha as convenções de `doc/PORTING_GUIDE.md` (nomes `$x`, getProperty/setProperty, etc.).
4. Diferenças legítimas de plataforma (ex.: jsdom/node-canvas vs Chrome real, arredondamento de anti-aliasing)
   podem ajustar o valor esperado **somente** com comentário `// PORT NOTE:` explicando a evidência. `skip:` só para
   casos genuinamente inaplicáveis (API exclusiva de Node/vitest), com motivo.
5. Não faça commits git. Não edite arquivos de teste de outros lotes. Não adicione dependências.
6. Relatório final: tabela por spec (casos TS / casos Dart / skips com motivo / passando), lista de bugs da `lib`
   corrigidos (arquivo + causa + correção) e problemas não resolvidos.
