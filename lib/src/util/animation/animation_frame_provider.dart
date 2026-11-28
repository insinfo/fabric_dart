// Port of fabric.js `src/util/animation/AnimationFrameProvider.ts`.

import 'dart:async';
import 'dart:js_interop';

import '../../env/index.dart';

/// TS: `requestAnimFrame(callback: FrameRequestCallback): number`
///
/// PORT NOTE: the callback is bound to the current [Zone] (JS callbacks run
/// in the root zone otherwise), so errors thrown by animation callbacks are
/// reported to the zone that requested the frame.
int requestAnimFrame(void Function(double timestamp) callback) {
  final zoned = Zone.current.bindUnaryCallbackGuarded<double>(callback);
  return getFabricWindow().requestAnimationFrame(
    ((JSNumber t) => zoned(t.toDartDouble)).toJS,
  );
}

void cancelAnimFrame(int handle) =>
    getFabricWindow().cancelAnimationFrame(handle);
