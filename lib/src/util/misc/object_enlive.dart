// Port of fabric.js `src/util/misc/objectEnlive.ts`.
//
// PORT NOTE: options are JS-like maps, as everywhere else in the port:
// * `LoadImageOptions`: `{'signal': web.AbortSignal?, 'crossOrigin': String?,
//   'resourceValidator': FutureOr<bool> Function(String url)?}`
// * `EnlivenObjectOptions`: `{'signal', 'resourceValidator', 'reviver', ...}`
//   where `reviver` is
//   `(Map<String, dynamic> serializedObj, T? instance, [FabricError? error]) => T? | Future<T?>`
//   (a 2-arguments reviver is accepted too).

import 'dart:async';
import 'dart:js_interop';

import 'package:web/web.dart' as web;

import '../../class_registry.dart';
import '../internals/console.dart';
import '../internals/js_compat.dart';
import 'dom.dart';

/// TS: `Abortable & { crossOrigin?: TCrossOrigin }` (keys of the options map).
typedef LoadImageOptions = Map<String, dynamic>;

/// TS: `Abortable & { reviver? }` (keys of the options map).
typedef EnlivenObjectOptions = Map<String, dynamic>;

/// Loads image element from given url and resolve it, or catch.
/// @param {String} url URL representing an image
/// @param {LoadImageOptions} [options] image loading options
/// @returns {Promise<HTMLImageElement>} the loaded image.
Future<web.HTMLImageElement> loadImage(
  String url, [
  LoadImageOptions? options,
]) async {
  final signal = options?['signal'] as web.AbortSignal?;
  final crossOrigin = options?['crossOrigin'] as String?;
  final resourceValidator = options?['resourceValidator'] as Function?;
  if (signal != null && signal.aborted) {
    throw SignalAbortedError('loadImage');
  }
  if (url.isNotEmpty && resourceValidator != null) {
    final isAllowed = await Future<Object?>.value(
      (resourceValidator as dynamic)(url) as FutureOr<Object?>,
    );
    if (!jsTruthy(isAllowed)) {
      throw FabricError("Resource '$url' is not allowed");
    }
    if (signal != null && signal.aborted) {
      throw SignalAbortedError('loadImage');
    }
    return loadImage(url, {'signal': signal, 'crossOrigin': crossOrigin});
  }
  final completer = Completer<web.HTMLImageElement>();
  if (signal != null && signal.aborted) {
    throw SignalAbortedError('loadImage');
  }
  final img = createImage();
  JSFunction? abort;
  if (signal != null) {
    abort = ((web.Event err) {
      img.src = '';
      if (!completer.isCompleted) completer.completeError(err);
    }).toJS;
    signal.addEventListener(
      'abort',
      abort,
      web.AddEventListenerOptions(once: true),
    );
  }
  void done() {
    img.onload = null;
    img.onerror = null;
    if (abort != null) signal?.removeEventListener('abort', abort);
    if (!completer.isCompleted) completer.complete(img);
  }

  if (url.isEmpty) {
    done();
    return completer.future;
  }
  img.onload = ((web.Event _) => done()).toJS;
  img.onerror = ((web.Event _) {
    if (abort != null) signal?.removeEventListener('abort', abort);
    if (!completer.isCompleted) {
      completer.completeError(FabricError('Error loading ${img.src}'));
    }
  }).toJS;
  if (crossOrigin != null && crossOrigin.isNotEmpty) {
    img.crossOrigin = crossOrigin;
  }
  img.src = url;
  return completer.future;
}

/// Calls a user reviver with 3 arguments when it accepts them, else with 2.
Future<Object?> _callReviver(
  Function reviver,
  Object? serializedObj,
  Object? instance, [
  Object? error,
]) async {
  final Object? result;
  if (reviver is Object? Function(Never, Never, Never)) {
    result = (reviver as dynamic)(serializedObj, instance, error);
  } else {
    result = (reviver as dynamic)(serializedObj, instance);
  }
  if (result is Future) {
    return await result;
  }
  return result;
}

void _disposeInstance(Object? instance) {
  try {
    (instance as dynamic).dispose();
  } on NoSuchMethodError {
    // instance has no dispose method
  }
}

/// @TODO type this correctly.
/// Creates corresponding fabric instances from their object representations
/// @param {Object[]} objects Objects to enliven
/// @param {EnlivenObjectOptions} [options]
/// @param {(serializedObj: object, instance: FabricObject) => any} [options.reviver] Method for further parsing of object elements,
/// called after each fabric object created.
/// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
/// @returns {Promise<FabricObject[]>}
Future<List<T>> enlivenObjects<T>(
  List<Object?> objects, [
  EnlivenObjectOptions? options,
]) {
  final rest = <String, dynamic>{...?options};
  final signal = rest.remove('signal') as web.AbortSignal?;
  final reviver = (rest.remove('reviver') as Function?) ?? _noopReviver;
  final completer = Completer<List<T>>();
  final instances = <T>[];
  final JSFunction rejectJs = ((web.Event e) {
    if (!completer.isCompleted) completer.completeError(e);
  }).toJS;
  if (signal != null) {
    signal.addEventListener(
      'abort',
      rejectJs,
      web.AddEventListenerOptions(once: true),
    );
  }
  void cleanupListener() {
    signal?.removeEventListener('abort', rejectJs);
  }

  () async {
    try {
      // Promise.allSettled
      final settled = await Future.wait(objects.map((obj) {
        final map = obj as Map;
        final type = map['type'] as String;
        final future = classRegistry.getClass(type).fromObject!(
          Map<String, dynamic>.from(map),
          <String, dynamic>{'signal': signal, ...rest},
        );
        return future.then<_Settled>(
          (value) => _Settled.fulfilled(value),
          onError: (Object reason) => _Settled.rejected(reason),
        );
      }).toList());
      for (var index = 0; index < settled.length; index++) {
        final result = settled[index];
        if (result.fulfilled) {
          await _callReviver(reviver, objects[index], result.value);
          instances.add(result.value as T);
        } else {
          final fallback = await _callReviver(
            reviver,
            objects[index],
            null,
            result.reason,
          );
          if (jsTruthy(fallback)) {
            instances.add(fallback as T);
          }
        }
      }
      if (!completer.isCompleted) completer.complete(instances);
    } catch (error, stack) {
      // cleanup
      instances.forEach(_disposeInstance);
      if (!completer.isCompleted) completer.completeError(error, stack);
    } finally {
      cleanupListener();
    }
  }();
  return completer.future;
}

Object? _noopReviver(Object? serializedObj, Object? instance,
        [Object? error]) =>
    null;

class _Settled {
  _Settled.fulfilled(this.value)
      : fulfilled = true,
        reason = null;
  _Settled.rejected(this.reason)
      : fulfilled = false,
        value = null;

  final bool fulfilled;
  final Object? value;
  final Object? reason;
}

/// Creates corresponding fabric instances residing in an object, e.g. `clipPath`
/// @param {Object} object with properties to enlive ( fill, stroke, clipPath, path )
/// @param {object} [options]
/// @param {AbortSignal} [options.signal] handle aborting, see https://developer.mozilla.org/en-US/docs/Web/API/AbortController/signal
/// @returns {Promise<Record<string, FabricObject | TFiller | null>>} the input object with enlived values
Future<Map<String, dynamic>> enlivenObjectEnlivables(
  Map<String, dynamic> serializedObject, [
  Map<String, dynamic>? options,
]) {
  final rest = <String, dynamic>{...?options};
  final signal = rest.remove('signal') as web.AbortSignal?;
  final completer = Completer<Map<String, dynamic>>();
  final instances = <Object?>[];
  final JSFunction rejectJs = ((web.Event e) {
    if (!completer.isCompleted) completer.completeError(e);
  }).toJS;
  if (signal != null) {
    signal.addEventListener(
      'abort',
      rejectJs,
      web.AddEventListenerOptions(once: true),
    );
  }
  // enlive every possible property
  final promises = serializedObject.values.map((value) {
    if (!jsTruthy(value)) {
      return Future<Object?>.value(value);
    }
    /**
     * clipPath or shadow or gradient or text on a path or a pattern,
     * or the backgroundImage or overlayImage of canvas
     * If we have a type and there is a class registered for it, we enlive it.
     * If there is no class registered for it we return the value as is
     * */
    if (value is Map &&
        value['type'] is String &&
        classRegistry.has(value['type'] as String)) {
      return enlivenObjects<Object?>([
        value
      ], {
        'signal': signal,
        ...rest,
      }).then<Object?>((list) {
        final enlived = list.isNotEmpty ? list[0] : null;
        if (enlived != null) instances.add(enlived);
        return enlived;
      });
    }
    return Future<Object?>.value(value);
  }).toList();
  final keys = serializedObject.keys.toList();
  Future.wait(promises).then((enlived) {
    final acc = <String, dynamic>{};
    for (var index = 0; index < enlived.length; index++) {
      acc[keys[index]] = enlived[index];
    }
    return acc;
  }).then((value) {
    if (!completer.isCompleted) completer.complete(value);
  }).catchError((Object error, StackTrace stack) {
    // cleanup
    instances.forEach(_disposeInstance);
    if (!completer.isCompleted) completer.completeError(error, stack);
  }).whenComplete(() {
    signal?.removeEventListener('abort', rejectJs);
  });
  return completer.future;
}
