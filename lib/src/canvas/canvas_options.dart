// Port of fabric.js `src/canvas/CanvasOptions.ts`.
//
// The TS interfaces (`CanvasTransformOptions`, `CanvasSelectionOptions`,
// `CanvasCursorOptions`, `TargetFindOptions`, `CanvasEventsOptions`,
// `CanvasOptions`) only describe the options object shape. In Dart options are
// `Map<String, dynamic>` (TS `TCanvasOptions`) and the properties are declared
// as fields of `SelectableCanvas` / `Canvas`. Only the defaults are ported.
//
// Modifier keys (`TOptionalModifierKey`) are `String?` holding one of
// `'altKey' | 'shiftKey' | 'ctrlKey' | 'metaKey'`; `selectionKey` may also be a
// `List<String>`.

/// TS: `export type TCanvasOptions = TOptions<CanvasOptions>;`
typedef TCanvasOptions = Map<String, dynamic>;

/// TS: `export const canvasDefaults: TOptions<CanvasOptions>`
final Map<String, dynamic> canvasDefaults = <String, dynamic>{
  'uniformScaling': true,
  'uniScaleKey': 'shiftKey',
  'centeredScaling': false,
  'centeredRotation': false,
  'centeredKey': 'altKey',
  'altActionKey': 'shiftKey',

  'selection': true,
  'selectionKey': 'shiftKey',
  'selectionColor': 'rgba(100, 100, 255, 0.3)',
  'selectionDashArray': <double>[],
  'selectionBorderColor': 'rgba(255, 255, 255, 0.3)',
  'selectionLineWidth': 1.0,
  'selectionFullyContained': false,

  'hoverCursor': 'move',
  'moveCursor': 'move',
  'defaultCursor': 'default',
  'freeDrawingCursor': 'crosshair',
  'notAllowedCursor': 'not-allowed',

  'perPixelTargetFind': false,
  'targetFindTolerance': 0,
  'skipTargetFind': false,

  'stopContextMenu': true,
  'fireRightClick': true,
  'fireMiddleClick': true,
  'enablePointerEvents': false,

  'containerClass': 'canvas-container',
  'preserveObjectStacking': true,
};
