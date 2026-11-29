// Runs in the BROWSER (compiled with `dart compile js`, see
// test/e2e/support/build.dart).
//
// Port of packages/e2e/tests/test.ts (`before`, `beforeAll`, `after`,
// `afterAll`, `canvasMap`, `objectMap`, `__setupFabricHook`,
// `__teardownFabricHook`) plus the asset globals of setup/setupApp.ts and
// fixtures/base.ts (`getAssetName`, `getFixtureName`, `getAsset`, `getImage`).
//
// Playwright serializes the closures passed to `executeInBrowser`/`evaluate`
// and runs them in the page. Dart closures cannot cross the VM → browser
// boundary, so each such closure becomes a named command registered here
// (`registerCommand`, `registerCanvasCommand`, `registerObjectCommand`) by the
// test's `app.dart`, and the VM side calls it by name through the JS bridge
// `globalThis.__e2e.call(name, jsonArgs) → Promise<jsonString>`.
//
// The commands used by utils/CanvasUtil.ts, utils/ObjectUtil.ts and
// utils/TextUtil.ts are built in (see `registerBuiltinCommands`).
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;
import 'package:web/web.dart' as web;

/// A browser app of one e2e test folder (TS `index.ts` + optional
/// `index.html`).
class E2EApp {
  const E2EApp(this.setup, {this.html});

  /// Port of `index.ts`: registers the `before*`/`after*` callbacks and the
  /// commands of the spec.
  final void Function() setup;

  /// Port of the optional `index.html` (replaces the `body` of the site).
  final String? html;
}

/// Result of a [before] callback (TS `{ canvas, objects? }`).
typedef BeforeResult = ({Canvas canvas, Map<String, FabricObject>? objects});

/// TS `window.canvasMap`.
final Map<web.HTMLCanvasElement, Canvas> canvasMap = {};

/// TS `window.objectMap`.
final Map<String, FabricObject> objectMap = {};

final List<Future<void>> _setupTasks = [];
final List<FutureOr<void> Function()> _teardownTasks = [];

web.HTMLCanvasElement _queryCanvas(String selector) {
  final el = web.document.querySelector(selector);
  if (el == null) throw StateError('No element matches "$selector"');
  return el as web.HTMLCanvasElement;
}

/// The fabric canvas created for the element matching [selector] (TS
/// `canvasMap.get(document.querySelector(selector))`).
Canvas canvasFor(String selector) {
  final el = _queryCanvas(selector);
  for (final entry in canvasMap.entries) {
    if (identical(entry.key, el) || entry.key == el) return entry.value;
  }
  throw StateError('No fabric canvas registered for "$selector"');
}

/// The object registered under [objectId] (TS `objectMap.get(objectId)`).
FabricObject objectFor(String objectId) {
  final object = objectMap[objectId];
  if (object == null) throw StateError('Unknown object id "$objectId"');
  return object;
}

/// TS `before(selector, cb)`.
///
/// [cb] **IMPORTANT** returns a map of objects for the VM side to access
/// during tests (`ObjectUtil(page, '<key>')`).
void before(String selector,
    FutureOr<BeforeResult> Function(web.HTMLCanvasElement el) cb) {
  // TS: `Promise.resolve().then(async () => {...})`
  final task = Future<void>.microtask(() async {
    final el = _queryCanvas(selector);
    final result = await cb(el);
    canvasMap[el] = result.canvas;
    (result.objects ?? const {}).forEach((key, value) {
      if (objectMap.containsKey(key)) {
        throw StateError(
            'Object identifiers must be unique: $key is already defined');
      }
      objectMap[key] = value;
    });
  });
  // the error is reported by `__setupFabricHook`
  task.ignore();
  _setupTasks.add(task);
}

/// TS `beforeAll(cb, options)`: call this **once** to initialize the default
/// canvas (`#canvas`).
///
/// [cb] **IMPORTANT** returns a map of objects for the VM side to access
/// during tests.
void beforeAll(
  FutureOr<Map<String, FabricObject>?> Function(Canvas canvas) cb, [
  Map<String, dynamic> options = const {},
]) {
  before('#canvas', (el) async {
    final canvas = Canvas(el, Map<String, dynamic>.of(options));
    final objects = await cb(canvas) ?? const <String, FabricObject>{};
    return (canvas: canvas, objects: objects);
  });
}

/// TS `after(selector, cb)`.
void after(String selector, FutureOr<void> Function(Canvas canvas) cb) {
  _teardownTasks.add(() => cb(canvasFor(selector)));
}

/// TS `afterAll(cb)`.
void afterAll(FutureOr<void> Function(Canvas canvas) cb) =>
    after('#canvas', cb);

// ---------------------------------------------------------------------------
// assets (setup/setupApp.ts, fixtures/base.ts)

/// TS `getAssetName`: url of `test/visual/assets/<name>`.
String getAssetName(String name) => '/test/visual/assets/$name';

/// TS `getFixtureName`: url of `test/fixtures/<name>`.
String getFixtureName(String name) => '/test/fixtures/$name';

/// TS `getAsset`: text content of an asset.
Future<String> getAsset(String name) async {
  final res = await web.window.fetch(getAssetName(name).toJS).toDart;
  return (await res.text().toDart).toDart;
}

/// TS `getImage(fabric, filename)`: loads a fixture image element.
Future<web.HTMLImageElement> getImage(String filename) {
  final completer = Completer<web.HTMLImageElement>();
  final img = getFabricDocument().createElement('img') as web.HTMLImageElement;
  img.onload = ((web.Event _) {
    img.onerror = null;
    img.onload = null;
    completer.complete(img);
  }).toJS;
  img.onerror = ((web.Event _) {
    img.onerror = null;
    img.onload = null;
    completer.completeError(StateError('Cannot load image $filename'));
  }).toJS;
  img.src = getFixtureName(filename);
  return completer.future;
}

// ---------------------------------------------------------------------------
// commands

/// Handler of a command: receives the JSON-decoded args, returns a value
/// converted with [toJsonValue].
typedef CommandHandler = FutureOr<Object?> Function(Map<String, dynamic> args);

final Map<String, CommandHandler> _commands = {};

/// Reserved arg keys set by the VM `CanvasUtil`/`ObjectUtil`.
const String selectorArg = r'$selector';
const String objectIdArg = r'$objectId';

/// Registers a page-level command (TS `page.evaluate(fn, args)`), called
/// from the VM with `page.call(name, args)`.
void registerCommand(String name, CommandHandler handler) {
  if (_commands.containsKey(name)) {
    throw StateError('Command "$name" is already registered');
  }
  _commands[name] = handler;
}

/// Registers a command run against a fabric canvas (TS
/// `canvasUtil.executeInBrowser((canvas, args) => ..., args)`), called from
/// the VM with `canvasUtil.executeInBrowser(name, args)`.
void registerCanvasCommand(
    String name,
    FutureOr<Object?> Function(Canvas canvas, Map<String, dynamic> args)
        handler) {
  registerCommand(
      name,
      (args) =>
          handler(canvasFor(args[selectorArg] as String? ?? '#canvas'), args));
}

/// Registers a command run against an object of [objectMap] (TS
/// `objectUtil.executeInBrowser((object, args) => ..., args)`), called from
/// the VM with `objectUtil.executeInBrowser(name, args)`.
void registerObjectCommand(
    String name,
    FutureOr<Object?> Function(FabricObject object, Map<String, dynamic> args)
        handler) {
  registerCommand(
      name, (args) => handler(objectFor(args[objectIdArg] as String), args));
}

/// Reads a `{x, y}` JSON value as a [Point].
Point pointFromJson(Object? value) {
  final map = value as Map;
  return Point((map['x'] as num).toDouble(), (map['y'] as num).toDouble());
}

/// Converts a Dart value into something `jsonEncode` accepts, mirroring the
/// by-value serialization Playwright applies to `evaluate` results.
Object? toJsonValue(Object? value) {
  if (value == null || value is bool || value is String) return value;
  if (value is num) {
    // JSON cannot carry NaN/Infinity (Playwright returns them, we use null)
    return value.isFinite ? value : null;
  }
  if (value is TOCoord) {
    return {
      'x': value.x,
      'y': value.y,
      'corner': toJsonValue(value.corner),
      'touchCorner': toJsonValue(value.touchCorner),
    };
  }
  if (value is XY) return {'x': value.x, 'y': value.y};
  if (value is TCornerPoint) {
    return {
      'tl': toJsonValue(value.tl),
      'tr': toJsonValue(value.tr),
      'bl': toJsonValue(value.bl),
      'br': toJsonValue(value.br),
    };
  }
  if (value is TBBox) {
    return {
      'left': value.left,
      'top': value.top,
      'width': value.width,
      'height': value.height,
    };
  }
  if (value is Map) {
    return {
      for (final e in value.entries) e.key.toString(): toJsonValue(e.value)
    };
  }
  if (value is Iterable) return [for (final v in value) toJsonValue(v)];
  if (value is FabricObject) return toJsonValue(value.toObject());
  try {
    // Shadow, Gradient, Pattern, TSize...
    // ignore: avoid_dynamic_calls
    final Object? asMap = (value as dynamic).toObject();
    return toJsonValue(asMap);
  } on NoSuchMethodError {
    try {
      // ignore: avoid_dynamic_calls
      final Object? asMap = (value as dynamic).toMap();
      return toJsonValue(asMap);
    } on NoSuchMethodError {
      return value.toString();
    }
  }
}

/// Built in commands used by the VM `CanvasUtil`, `ObjectUtil` and
/// `TextUtil` (utils/*.ts).
void registerBuiltinCommands() {
  // CanvasUtil
  registerCanvasCommand('renderAll', (canvas, _) {
    canvas.renderAll();
    return null;
  });
  registerCommand(
      'makeBoundingBoxFromPoints',
      (args) => util.makeBoundingBoxFromPoints(
          [for (final p in args['points'] as List) pointFromJson(p)]));

  // ObjectUtil
  registerObjectCommand(
      'getObjectCenter',
      (object, _) =>
          object.getCenterPoint().transform(object.canvas!.viewportTransform));
  registerObjectCommand('getObjectCoords', (object, _) => object.getCoords());
  registerObjectCommand('getObjectControlPoint',
      (object, args) => object.oCoords[args['controlName'] as String]);
  registerObjectCommand('positionByLeftTop', (object, args) {
    object.positionByLeftTop(pointFromJson(args['point']));
    object.setCoords();
    object.canvas?.renderAll();
    return null;
  });
  registerObjectCommand('setPositionByOrigin', (object, args) {
    object.setPositionByOrigin(
        pointFromJson(args['point']), args['originX']!, args['originY']!);
    object.setCoords();
    object.canvas?.renderAll();
    return null;
  });
  // `expectObjectToMatch`: reads the requested (TS) property names.
  registerObjectCommand('snapshotProperties', (object, args) {
    return {
      for (final key in (args['keys'] as List).cast<String>())
        key: object.getProperty(key),
    };
  });

  // TextUtil
  registerObjectCommand('getCanvasCursorPositionAt', (object, args) {
    final text = object as IText;
    final b = text.$getCursorBoundaries(args['index'] as int, true);
    // add extra 10 pixels to avoid controls
    final point = Point(b.left + b.leftOffset + 10, b.top + b.topOffset + 10);
    return point.transform(text.calcTransformMatrix());
  });
  registerObjectCommand('isCursorActive', (object, _) {
    return [
      object.getProperty('_currentTickState'),
      object.getProperty('_currentTickCompleteState'),
      // ignore: avoid_dynamic_calls
    ].any((anim) => anim != null && !((anim as dynamic).isDone() as bool));
  });
}

Future<String> _call(String name, String argsJson) async {
  final handler = _commands[name];
  if (handler == null) throw StateError('Unknown e2e command "$name"');
  final decoded = jsonDecode(argsJson);
  final args =
      decoded is Map ? Map<String, dynamic>.from(decoded) : <String, dynamic>{};
  final result = await handler(args);
  return jsonEncode(toJsonValue(result));
}

@JS('Error')
extension type _JSError._(JSObject _) implements JSObject {
  external _JSError(String message);
}

/// Runs [body] and returns its result as a JS promise; a Dart error rejects
/// it with a JS `Error` carrying the Dart message and stack (surfaced to the
/// VM by puppeteer's `evaluate`).
JSPromise<JSString> _guard(Future<String> Function() body) {
  return JSPromise<JSString>((JSFunction resolve, JSFunction reject) {
    Future<String>.sync(body).then((value) {
      resolve.callAsFunction(null, value.toJS);
    }, onError: (Object e, StackTrace s) {
      reject.callAsFunction(null, _JSError('$e\n$s'));
    });
  }.toJS);
}

/// Installs `globalThis.__e2e` (and the TS hooks `__setupFabricHook` /
/// `__teardownFabricHook`).
void installBridge() {
  JSPromise<JSString> setupHook() => _guard(() async {
        await Future.wait(_setupTasks);
        return 'null';
      });
  JSPromise<JSString> teardownHook() => _guard(() async {
        await Future.wait(_teardownTasks.map((cb) async => cb()));
        return 'null';
      });
  final bridge = JSObject();
  bridge['setup'] = setupHook.toJS;
  bridge['teardown'] = teardownHook.toJS;
  bridge['call'] = ((JSString name, JSString args) =>
      _guard(() => _call(name.toDart, args.toDart))).toJS;
  bridge['commands'] = (() => _commands.keys.toList().jsify()).toJS;
  globalContext['__setupFabricHook'] = setupHook.toJS;
  globalContext['__teardownFabricHook'] = teardownHook.toJS;
  globalContext['__e2e'] = bridge;
}
