// Port of fabric.js `src/controls/fireEvent.ts`.

import '../event_type_defs.dart';
import '../shapes/object/fabric_object.dart';

/// TS: `fireEvent(eventName, options: ObjectModificationEvents[eventName])`.
/// [options] must contain a `transform` key ([Transform]).
void fireEvent(
  TModificationEvents eventName,
  Map<String, dynamic> options,
) {
  final FabricObject target = (options['transform'] as Transform).target;
  target.canvas?.fire('object:$eventName', <String, dynamic>{
    ...options,
    'target': target,
  });
  target.fire(eventName, options);
}
