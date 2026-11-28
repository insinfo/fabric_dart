// Demo of fabric_dart. Build: `dart run build_runner serve web` (or
// `dart compile js web/main.dart -o web/main.dart.js`) and open web/index.html.

import 'dart:convert';
import 'dart:js_interop';
import 'dart:math' as math;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:web/web.dart' as web;

const _svg = '''
<svg xmlns="http://www.w3.org/2000/svg" width="120" height="120" viewBox="0 0 120 120">
  <defs>
    <linearGradient id="g" x1="0" y1="0" x2="1" y2="1">
      <stop offset="0" stop-color="#f6ad55"/>
      <stop offset="1" stop-color="#c53030"/>
    </linearGradient>
  </defs>
  <path d="M60 10 L72 45 L110 45 L79 67 L91 104 L60 82 L29 104 L41 67 L10 45 L48 45 Z"
        fill="url(#g)" stroke="#742a2a" stroke-width="3"/>
</svg>
''';

final _rnd = math.Random();
double _rand(num min, num max) => min + _rnd.nextDouble() * (max - min);

late Canvas canvas;

void main() {
  canvas = Canvas('c', {
    'backgroundColor': '#f7fafc',
    'preserveObjectStacking': true,
  });

  canvas.add([
    Rect({
      'left': 160,
      'top': 140,
      'width': 160,
      'height': 100,
      'fill': '#63b3ed',
      'stroke': '#2b6cb0',
      'strokeWidth': 2,
      'rx': 12,
      'ry': 12,
      'angle': -8,
    }),
    Circle({
      'left': 420,
      'top': 180,
      'radius': 60,
      'fill': Gradient({
        'type': 'radial',
        'coords': {'x1': 60, 'y1': 60, 'r1': 5, 'x2': 60, 'y2': 60, 'r2': 60},
        'colorStops': [
          {'offset': 0, 'color': '#fefcbf'},
          {'offset': 1, 'color': '#d69e2e'},
        ],
      }),
      'shadow': Shadow('rgba(0,0,0,0.3) 4px 4px 10px'),
    }),
    IText('Clique duas vezes\npara editar', {
      'left': 660,
      'top': 160,
      'fontFamily': 'Georgia',
      'fontSize': 28,
      'fill': '#2d3748',
      'textAlign': 'center',
    }),
    Textbox('Textbox com quebra automática de linha ao redimensionar.', {
      'left': 300,
      'top': 400,
      'width': 260,
      'fontSize': 18,
      'fill': '#4a5568',
    }),
  ]);

  canvas.on(
      'selection:created', (e) => _log('selecionado: ${_names(e.selected)}'));
  canvas.on('object:modified', (e) => _log('modificado: ${_name(e.target)}'));
  canvas.on('path:created', (e) => _log('traço criado'));

  _button(
      'add-rect',
      () => _addAndSelect(Rect({
            'left': _rand(80, 820),
            'top': _rand(80, 440),
            'width': _rand(40, 140),
            'height': _rand(40, 140),
            'fill': _randomColor(),
          })));
  _button(
      'add-circle',
      () => _addAndSelect(Circle({
            'left': _rand(80, 820),
            'top': _rand(80, 440),
            'radius': _rand(20, 70),
            'fill': _randomColor(),
          })));
  _button(
      'add-triangle',
      () => _addAndSelect(Triangle({
            'left': _rand(80, 820),
            'top': _rand(80, 440),
            'width': 100,
            'height': 90,
            'fill': _randomColor(),
          })));
  _button(
      'add-text',
      () => _addAndSelect(IText('Texto', {
            'left': _rand(80, 820),
            'top': _rand(80, 440),
            'fontSize': 32,
            'fill': _randomColor(),
          })));
  _button('add-svg', () async {
    final parsed = await loadSVGFromString(_svg);
    final objects = parsed.objects.whereType<FabricObject>().toList();
    final star = objects.length == 1
        ? objects.first
        : Group(objects, {'subTargetCheck': false});
    star.set({'left': _rand(100, 800), 'top': _rand(100, 420)});
    _addAndSelect(star);
  });
  _button('draw', () {
    canvas.isDrawingMode = !canvas.isDrawingMode;
    if (canvas.isDrawingMode) {
      canvas.freeDrawingBrush = PencilBrush(canvas)
        ..color = '#805ad5'
        ..width = 6;
    }
    web.document
        .getElementById('draw')!
        .classList
        .toggle('active', canvas.isDrawingMode);
  });
  _button('group', () {
    final active = canvas.getActiveObjects();
    if (active.length < 2) return;
    canvas.discardActiveObject();
    canvas.remove(active);
    final group = Group(active);
    canvas.add([group]);
    canvas.setActiveObject(group);
    canvas.requestRenderAll();
  });
  _button('delete', () {
    final active = canvas.getActiveObjects();
    canvas.discardActiveObject();
    canvas.remove(active);
    canvas.requestRenderAll();
  });
  _button('zoom-in', () => _zoom(1.2));
  _button('zoom-out', () => _zoom(1 / 1.2));
  _button('to-json', () {
    _output.value = const JsonEncoder.withIndent('  ').convert(canvas.toJSON());
    _log('JSON exportado (${canvas.getObjects().length} objetos)');
  });
  _button('from-json', () async {
    final text = _output.value.trim();
    if (text.isEmpty) return;
    await canvas.loadFromJSON(text);
    canvas.requestRenderAll();
    _log('JSON carregado');
  });
  _button('to-svg', () {
    _output.value = canvas.toSVG();
    _log('SVG exportado');
  });

  canvas.requestRenderAll();
}

void _zoom(double factor) {
  final center = Point(canvas.width / 2, canvas.height / 2);
  canvas.zoomToPoint(center, canvas.getZoom() * factor);
}

void _addAndSelect(FabricObject obj) {
  canvas.add([obj]);
  canvas.setActiveObject(obj);
  canvas.requestRenderAll();
}

String _randomColor() =>
    'hsl(${_rnd.nextInt(360)}, 65%, ${45 + _rnd.nextInt(20)}%)';

String _name(Object? o) => o is FabricObject ? o.constructorType : '-';
String _names(Object? list) =>
    list is List ? list.map(_name).join(', ') : _name(list);

web.HTMLTextAreaElement get _output =>
    web.document.getElementById('output')! as web.HTMLTextAreaElement;

void _log(String msg) => web.document.getElementById('log')!.textContent = msg;

void _button(String id, void Function() onClick) {
  web.document.getElementById(id)!.addEventListener(
        'click',
        ((web.Event _) => onClick()).toJS,
      );
}
