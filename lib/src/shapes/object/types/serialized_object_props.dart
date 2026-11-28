// Port of fabric.js `src/shapes/Object/types/SerializedObjectProps.ts`.
//
// PORT NOTE: documentation only, options are `Map<String, dynamic>`.

import 'base_props.dart';
import 'fill_stroke_props.dart';

/// TS: `interface SerializedObjectProps extends BaseProps, FillStrokeProps`.
/// The serialized form (output of `toObject`).
typedef SerializedObjectProps = Map<String, dynamic>;

/// TS: `interface ClipPathProps`.
typedef ClipPathProps = Map<String, dynamic>;

const List<String> clipPathPropsKeys = <String>[
  'inverted',
  'absolutePositioned'
];

const List<String> serializedObjectPropsKeys = <String>[
  ...basePropsKeys,
  ...fillStrokePropsKeys,
  'opacity',
  'globalCompositeOperation',
  'backgroundColor',
  'shadow',
  'visible',
  'clipPath',
];
