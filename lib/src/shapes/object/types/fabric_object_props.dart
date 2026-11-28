// Port of fabric.js `src/shapes/Object/types/FabricObjectProps.ts`.
//
// PORT NOTE: documentation only, options are `Map<String, dynamic>`.

import 'border_props.dart';
import 'control_props.dart';
import 'lock_interaction_props.dart';
import 'object_props.dart';

/// TS: `interface FabricObjectProps extends ObjectProps, ControlProps,
/// BorderProps, LockInteractionProps`.
typedef FabricObjectProps = Map<String, dynamic>;

const List<String> fabricObjectPropsKeys = <String>[
  ...objectPropsKeys,
  ...controlPropsKeys,
  ...borderPropsKeys,
  ...lockInteractionPropsKeys,
  'noScaleCache',
  'hoverCursor',
  'moveCursor',
  'selectionBackgroundColor',
  'perPixelTargetFind',
  'selectable',
  'evented',
  'activeOn',
];
