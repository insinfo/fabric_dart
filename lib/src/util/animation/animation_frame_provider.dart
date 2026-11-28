// Port of fabric.js `src/util/animation/AnimationFrameProvider.ts`.

import 'dart:js_interop';

import '../../env/index.dart';

/// TS: `requestAnimFrame(callback: FrameRequestCallback): number`
int requestAnimFrame(void Function(double timestamp) callback) =>
    getFabricWindow().requestAnimationFrame(
      ((JSNumber t) => callback(t.toDartDouble)).toJS,
    );

void cancelAnimFrame(int handle) =>
    getFabricWindow().cancelAnimationFrame(handle);
