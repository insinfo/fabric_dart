// Port of fabric.js `src/controls/wrapWithFireEvent.ts`.

import '../event_type_defs.dart';
import 'fire_event.dart';
import 'util.dart';

/// Wrap an action handler with firing an event if the action is performed
/// @param {TModificationEvents} eventName the event we want to fire
/// @param {TransformActionHandler<T>} actionHandler the function to wrap
/// @param {object} extraEventInfo extra information to pas to the event handler
/// @return {TransformActionHandler<T>} a function with an action handler signature
TransformActionHandler wrapWithFireEvent(
  TModificationEvents eventName,
  TransformActionHandler actionHandler, [
  Map<String, dynamic>? extraEventInfo,
]) {
  return (eventData, transform, x, y) {
    final actionPerformed = actionHandler(eventData, transform, x, y);
    if (actionPerformed) {
      fireEvent(eventName, <String, dynamic>{
        ...commonEventInfo(eventData, transform, x, y),
        ...?extraEventInfo,
      });
    }
    return actionPerformed;
  };
}
