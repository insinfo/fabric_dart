// Port of fabric.js `src/shapes/Object/types/ObjectProps.ts`.
//
// PORT NOTE: documentation only, options are `Map<String, dynamic>`.

import 'object_transform_props.dart';
import 'serialized_object_props.dart';

/// TS: `interface ObjectProps extends SerializedObjectProps, ClipPathProps,
/// ObjectTransformActionProps`.
typedef ObjectProps = Map<String, dynamic>;

const List<String> objectPropsKeys = <String>[
  ...serializedObjectPropsKeys,
  ...clipPathPropsKeys,
  ...objectTransformActionPropsKeys,
  'canvas',
  'minScaleLimit',
  'objectCaching',
  'includeDefaultValues',
  'excludeFromExport',
];
