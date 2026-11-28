// Port of fabric.js `src/Observable.ts`.

/// Payload delivered to every event handler.
///
/// Fabric.js passes plain JS objects (`{ e, target, pointer, ... }`) to its
/// handlers and frequently spreads/mutates them. To keep that flexibility the
/// Dart port wraps a `Map<String, dynamic>` (the same map instance is shared,
/// so mutations made by a handler are visible to the emitter, exactly like in
/// JS) and exposes typed convenience getters for the common keys.
class FabricEvent {
  FabricEvent([Map<String, dynamic>? data])
      : data = data ?? <String, dynamic>{};

  /// The underlying (shared, mutable) payload.
  final Map<String, dynamic> data;

  dynamic operator [](String key) => data[key];
  void operator []=(String key, dynamic value) => data[key] = value;
  bool containsKey(String key) => data.containsKey(key);

  // Common keys. Typed as `dynamic` on purpose so that this file has no
  // dependency on the rest of the library; cast at the call site
  // (e.g. `e.target as FabricObject?`).

  /// The originating DOM event (`web.Event`), key `e`.
  dynamic get e => data['e'];

  /// Event target (usually a `FabricObject`), key `target`.
  dynamic get target => data['target'];

  /// `Point` in scene coordinates, key `scenePoint`.
  dynamic get scenePoint => data['scenePoint'];

  /// `Point` in viewport coordinates, key `viewportPoint`.
  dynamic get viewportPoint => data['viewportPoint'];

  /// Legacy pointer, key `pointer`.
  dynamic get pointer => data['pointer'];

  /// Legacy absolute pointer, key `absolutePointer`.
  dynamic get absolutePointer => data['absolutePointer'];

  /// Current `Transform`, key `transform`.
  dynamic get transform => data['transform'];

  /// Sub targets list, key `subTargets`.
  dynamic get subTargets => data['subTargets'];

  /// Selected objects list, key `selected`.
  dynamic get selected => data['selected'];

  /// Deselected objects list, key `deselected`.
  dynamic get deselected => data['deselected'];

  /// Action name, key `action`.
  dynamic get action => data['action'];

  /// Path (brushes), key `path`.
  dynamic get path => data['path'];

  @override
  String toString() => 'FabricEvent($data)';
}

/// TS: `type TEventCallback<T = any> = (options: T) => any;`
typedef TEventCallback = void Function(FabricEvent options);

/// TS: `VoidFunction` disposer returned by `on`/`once`.
typedef VoidFunction = void Function();

/// Port of fabric.js `Observable`.
///
/// Differences from TS (Dart has no overloads):
/// * `on(handlersMap)`   -> [onMany]
/// * `once(handlersMap)` -> [onceMany]
/// * `off(handlersMap)`  -> [offMany]
/// * `off()`             -> `off()` (both args optional)
class Observable {
  /// TS: `private __eventListeners`
  final Map<String, List<TEventCallback>> $$eventListeners =
      <String, List<TEventCallback>>{};

  /// Observes specified event. Returns a disposer.
  VoidFunction on(String eventName, TEventCallback handler) {
    ($$eventListeners[eventName] ??= <TEventCallback>[]).add(handler);
    return () => off(eventName, handler);
  }

  /// TS `on({ 'event:name': handler, ... })`.
  VoidFunction onMany(Map<String, TEventCallback> handlers) {
    handlers.forEach(on);
    return () => offMany(handlers);
  }

  /// Observes specified event **once**. Returns a disposer.
  VoidFunction once(String eventName, TEventCallback handler) {
    late final VoidFunction disposer;
    void onceHandler(FabricEvent options) {
      handler(options);
      disposer();
    }

    disposer = on(eventName, onceHandler);
    return disposer;
  }

  /// TS `once({ 'event:name': handler, ... })`.
  VoidFunction onceMany(Map<String, TEventCallback> handlers) {
    final disposers = <VoidFunction>[];
    handlers.forEach((eventName, handler) {
      disposers.add(once(eventName, handler));
    });
    return () {
      for (final d in disposers) {
        d();
      }
    };
  }

  /// TS: `private _removeEventListener`
  void $removeEventListener(String eventName, [TEventCallback? handler]) {
    final listeners = $$eventListeners[eventName];
    if (listeners == null) {
      return;
    }
    if (handler != null) {
      final index = listeners.indexOf(handler);
      if (index > -1) {
        listeners.removeAt(index);
      }
    } else {
      $$eventListeners[eventName] = <TEventCallback>[];
    }
  }

  /// Unsubscribe listeners.
  /// * `off()` removes all listeners of all events;
  /// * `off(name)` removes all listeners of `name` (deprecated in fabric);
  /// * `off(name, handler)` removes one listener.
  void off([String? eventName, TEventCallback? handler]) {
    if (eventName == null) {
      for (final name in $$eventListeners.keys.toList()) {
        $removeEventListener(name);
      }
    } else {
      $removeEventListener(eventName, handler);
    }
  }

  /// TS `off({ 'event:name': handler, ... })`.
  /// A `null` handler removes every listener of that event (TS `undefined`).
  void offMany(Map<String, TEventCallback?> handlers) {
    handlers.forEach((eventName, handler) {
      $removeEventListener(eventName, handler);
    });
  }

  /// Fires event with an optional options object.
  ///
  /// [options] may be a `Map<String, dynamic>` or an existing [FabricEvent]
  /// (re-firing the same payload keeps sharing the same map).
  void fire(String eventName, [Object? options]) {
    final listeners = $$eventListeners[eventName];
    if (listeners == null || listeners.isEmpty) {
      return;
    }
    final FabricEvent event = options is FabricEvent
        ? options
        : FabricEvent(options is Map<String, dynamic>
            ? options
            : (options is Map
                ? Map<String, dynamic>.from(options)
                : <String, dynamic>{}));
    final listenersForEvent = List<TEventCallback>.of(listeners);
    for (var i = 0; i < listenersForEvent.length; i++) {
      listenersForEvent[i](event);
    }
  }
}
