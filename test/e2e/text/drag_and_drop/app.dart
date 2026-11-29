// Runs in the **BROWSER**. Port of tests/text/drag&drop/index.ts (+
// index.html) and of the closures run by index.spec.ts through
// `executeInBrowser`.
import 'dart:js_interop';

import 'package:fabric_dart/fabric_dart.dart';
// not exported (as in fabric.js): subclassed to emulate the spec's
// monkey-patching of `text['draggableTextDelegate']`
import 'package:fabric_dart/src/shapes/i_text/draggable_text_delegate.dart';
import 'package:fabric_dart/util.dart' as util;
import 'package:web/web.dart' as web;

import '../../app/test.dart';

const String html = '<canvas id="canvas" width="800" height="600"></canvas>\n'
    '<textarea id="textarea" rows="5"></textarea>';

final TextStyle _styles = {
  0: {
    0: {'fill': 'red', 'fontSize': 20},
    1: {'fill': 'red', 'fontSize': 30},
    2: {'fill': 'red', 'fontSize': 40},
    3: {'fill': 'red', 'fontSize': 50},
    4: {'fill': 'red', 'fontSize': 60},
    6: {'textBackgroundColor': 'yellow'},
    7: {
      'textBackgroundColor': 'yellow',
      'textDecoration': ' line-through',
      'linethrough': true,
      'textDecorationColor': 'orange',
    },
    8: {
      'textBackgroundColor': 'yellow',
      'textDecoration': ' line-through',
      'linethrough': true,
    },
    9: {'textBackgroundColor': 'yellow'},
  },
  1: {
    0: {'textDecoration': 'underline'},
    1: {'textDecoration': 'underline'},
    2: {
      'fill': 'green',
      'fontStyle': 'italic',
      'textDecoration': 'underline',
    },
    3: {
      'fill': 'green',
      'fontStyle': 'italic',
      'textDecoration': 'underline',
    },
    4: {
      'fill': 'green',
      'fontStyle': 'italic',
      'textDecoration': 'underline',
      'textDecorationColor': 'purple',
    },
  },
  2: {
    0: {'fill': 'blue', 'fontWeight': 'bold'},
    1: {'fill': 'blue', 'fontWeight': 'bold'},
    2: {'fill': 'blue', 'fontWeight': 'bold', 'fontSize': 63},
    4: {
      'textDecoration': ' underline',
      'underline': true,
    },
    5: {
      'textDecoration': ' underline',
      'underline': true,
    },
    6: {
      'textDecoration': ' overline',
      'overline': true,
    },
    7: {
      'textDecoration': ' overline',
      'overline': true,
    },
    8: {
      'textDecoration': ' overline',
      'overline': true,
      'textDecorationColor': 'red',
    },
  },
  3: {
    0: {'fill': '#666', 'textDecoration': 'line-through'},
    1: {'fill': '#666', 'textDecoration': 'line-through'},
    2: {'fill': '#666', 'textDecoration': 'line-through'},
    3: {'fill': '#666', 'textDecoration': 'line-through'},
    4: {'fill': '#666', 'textDecoration': 'line-through'},
    7: {'textDecoration': ' underline', 'underline': true},
    8: {'stroke': '#ff1e15', 'strokeWidth': 2},
    9: {'stroke': '#ff1e15', 'strokeWidth': 2},
  },
};

Map<String, Object?> _roundPoint(Point point) => {
      // JS Math.round
      'x': (point.x + 0.5).floor(),
      'y': (point.y + 0.5).floor(),
    };

Map<String, Object?> _pickEventKeys(
        Map<String, Object?> data, List<String> keys) =>
    {
      for (final key in keys)
        if (data.containsKey(key)) key: data[key],
      for (final e in data.entries)
        if (!keys.contains(e.key)) e.key: e.value,
    };

const _sharedEventKeys = [
  'viewportPoint',
  'scenePoint',
  'didDrop',
  'dropTarget',
  'pointer',
  'absolutePointer',
  'index',
  'action',
];

const _canvasEventKeys = [
  'e',
  'target',
  'subTargets',
  'dragSource',
  ..._sharedEventKeys,
  'canDrop',
];

const _objectEventKeys = ['e', 'target', 'subTargets', 'dragSource'];

const _objectDragHoverEventKeys = [
  'subTargets',
  'dragSource',
  'canDrop',
  'e',
  ..._sharedEventKeys,
  'target',
];

/// TS `JSON.parse(JSON.stringify(value))` with the `toJSON` overrides of
/// index.ts (canvas → `'canvas'`, objects → their key).
///
/// PORT NOTE: the Dart event maps carry `null` where the TS objects carry
/// `undefined` (e.g. `dropTarget`), so `null` map values are dropped like
/// `JSON.stringify` drops `undefined` (the snapshots contain no `null`).
Object? _jsonValue(Object? value, Map<Object, String> names) {
  if (value == null || value is bool || value is String || value is num) {
    return value;
  }
  final name = names[value];
  if (name != null) return name;
  if (value is Point) return {'x': value.x, 'y': value.y};
  if (value is Map) {
    return {
      for (final e in value.entries)
        if (e.value != null) '${e.key}': _jsonValue(e.value, names),
    };
  }
  if (value is Iterable) return [for (final v in value) _jsonValue(v, names)];
  if (value is FabricObject) return toJsonValue(value.toObject());
  if (value is JSObject && value.isA<web.Event>()) {
    // JSON.stringify(event): only the own `isTrusted` property
    return {'isTrusted': (value as web.Event).isTrusted};
  }
  return toJsonValue(value);
}

Object? _parseEvent(
    String type, FabricEvent ev, Object caller, Map<Object, String> names) {
  final data = Map<String, Object?>.of(ev.data);
  final pointer = data.remove('pointer');
  final absolutePointer = data.remove('absolutePointer');
  final target = data.remove('target');
  final keys = caller is Canvas
      ? _canvasEventKeys
      : type == 'dragenter' || type == 'dragleave'
          ? _objectDragHoverEventKeys
          : [..._objectEventKeys, ..._sharedEventKeys, 'canDrop'];
  return _jsonValue([
    type,
    _pickEventKeys({
      ...data,
      if (pointer != null) 'pointer': _roundPoint(pointer as Point),
      if (absolutePointer != null)
        'absolutePointer': _roundPoint(absolutePointer as Point),
      if (target != null) 'target': target,
    }, keys),
    caller,
  ], names);
}

class DragDropTestCanvas extends Canvas {
  DragDropTestCanvas([super.el, super.options]);

  List<Object?> eventStream = [];

  List<Object?> readEventStream() {
    final data = eventStream;
    eventStream = [];
    return data;
  }
}

/// PORT NOTE: the spec disables dragging/dropping by replacing methods at
/// runtime (`text.onDragStart = () => false`,
/// `text['draggableTextDelegate'].start = () => false`, ...). Dart methods
/// cannot be reassigned, so the test objects are a [Textbox] subclass whose
/// overridable hooks (and delegate) delegate to replaceable closures.
class _DragDropTestTextbox extends Textbox {
  _DragDropTestTextbox(super.text, [super.options]);

  bool Function(web.DragEvent e)? onDragStartOverride;
  bool Function(web.DragEvent e)? canDropOverride;

  _TestDraggableTextDelegate get testDelegate =>
      draggableTextDelegate as _TestDraggableTextDelegate;

  @override
  void initBehavior() {
    super.initBehavior();
    // the delegate is the only listener of the drag events of the target:
    // replacing it right away keeps the listeners order
    draggableTextDelegate.dispose();
    draggableTextDelegate = _TestDraggableTextDelegate(this);
  }

  @override
  bool onDragStart(web.DragEvent e) =>
      onDragStartOverride?.call(e) ?? super.onDragStart(e);

  @override
  bool canDrop(web.DragEvent e) => canDropOverride?.call(e) ?? super.canDrop(e);
}

class _TestDraggableTextDelegate extends DraggableTextDelegate {
  _TestDraggableTextDelegate(super.target);

  bool Function(TPointerEvent e)? startOverride;
  bool Function()? isActiveOverride;

  @override
  bool start(TPointerEvent e) => startOverride?.call(e) ?? super.start(e);

  @override
  bool isActive() => isActiveOverride?.call() ?? super.isActive();
}

const _commonEvents = [
  'dragstart',
  // 'dragover',
  // 'drag',
  'dragenter',
  'dragleave',
  'drop',
  'dragend',
];

void setup() {
  before('#canvas', (el) {
    final canvas = DragDropTestCanvas(el, {'width': 800, 'height': 500});
    const textValue = 'fabric.js sandbox';
    final a = _DragDropTestTextbox(textValue, {
      'originX': 'center',
      'width': 210,
      'splitByGrapheme': true,
      'styles': util.stylesFromArray([
        {
          'style': {
            'fontWeight': 'bold',
            'fontSize': 64,
          },
          'start': 0,
          'end': 9,
        },
      ], textValue),
    });
    a.setPositionByOrigin(Point(150, 20), 'center', 'top');
    a.setCoords();
    final b =
        _DragDropTestTextbox('lorem ipsum\ndolor\nsit Amet2\nconsectgetur', {
      'objectCaching': false,
      'fontFamily': 'Arial',
      'styles': _styles,
    });
    b.positionByLeftTop(Point(400, 20));
    b.setCoords();
    // TS `toJSON` overrides
    final names = <Object, String>{canvas: 'canvas', a: 'a', b: 'b'};
    for (final type in [
      ..._commonEvents,
      'text:selection:changed',
      'text:changed',
    ]) {
      canvas.on(type, (ev) {
        canvas.eventStream.add(_parseEvent(type, ev, canvas, names));
      });
    }
    for (final type in [..._commonEvents, 'selection:changed', 'changed']) {
      a.on(type,
          (ev) => canvas.eventStream.add(_parseEvent(type, ev, a, names)));
      b.on(type,
          (ev) => canvas.eventStream.add(_parseEvent(type, ev, b, names)));
    }

    canvas.add([a, b]);
    return (canvas: canvas, objects: {'a': a, 'b': b});
  });

  // `(canvas as DragDropTestCanvas).readEventStream()`
  registerCanvasCommand('readEventStream',
      (canvas, _) => (canvas as DragDropTestCanvas).readEventStream());

  // `[text['draggableTextDelegate'].isActive(), text.shouldStartDragging()]`
  registerObjectCommand('dragDelegateState', (object, _) {
    final text = object as IText;
    return [text.draggableTextDelegate.isActive(), text.shouldStartDragging()];
  });

  // `options.exec` of the 'Disabling Drag & Drop by disabling ...' tests
  registerObjectCommand('disableDrag', (object, args) {
    final text = object as _DragDropTestTextbox;
    switch (args['disabled'] as String) {
      case 'onDragStart':
        text.onDragStartOverride = (_) => false;
      case 'draggableTextDelegate#start':
        text.testDelegate.startOverride = (_) => false;
      case 'draggableTextDelegate#isActive':
        text.testDelegate.isActiveOverride = () => false;
      default:
        throw ArgumentError.value(args['disabled'], 'disabled');
    }
    return null;
  });

  // `text.canDrop = () => false`
  registerObjectCommand('disableDrop', (object, _) {
    (object as _DragDropTestTextbox).canDropOverride = (_) => false;
    return null;
  });
}
