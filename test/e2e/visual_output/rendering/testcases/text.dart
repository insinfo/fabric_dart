// Port of fabric.js
// `packages/e2e/tests/visual-output/rendering/testcases/text.ts`.
//
// PORT NOTE: `registerUbuntuFonts` only registers fonts for node-canvas
// (`typeof window === 'undefined'`); it is a no-op in the browser and is not
// ported. The case that needs those fonts is `disabled: 'browser'` upstream.
@TestOn('browser')
library;

import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/util.dart' as util;
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../render_case.dart';

Map<String, dynamic> get _loremIpsumTextOpts => <String, dynamic>{
      'objectCaching': false,
      'fontFamily': 'Arial',
      'styles': <String, dynamic>{
        '0': <String, dynamic>{
          '0': {'fill': 'red', 'fontSize': 20},
          '1': {'fill': 'red', 'fontSize': 30},
          '2': {'fill': 'red', 'fontSize': 40},
          '3': {'fill': 'red', 'fontSize': 50},
          '4': {'fill': 'red', 'fontSize': 60},
          '6': {'textBackgroundColor': 'yellow'},
          '7': {
            'textBackgroundColor': 'yellow',
            'textDecoration': ' line-through',
            'linethrough': true,
          },
          '8': {
            'textBackgroundColor': 'yellow',
            'textDecoration': ' line-through',
            'linethrough': true,
          },
          '9': {'textBackgroundColor': 'yellow'},
        },
        '1': <String, dynamic>{
          '0': {'textDecoration': 'underline'},
          '1': {'textDecoration': 'underline'},
          '2': {
            'fill': 'green',
            'fontStyle': 'italic',
            'textDecoration': 'underline',
          },
          '3': {
            'fill': 'green',
            'fontStyle': 'italic',
            'textDecoration': 'underline',
          },
          '4': {
            'fill': 'green',
            'fontStyle': 'italic',
            'textDecoration': 'underline',
          },
        },
        '2': <String, dynamic>{
          '0': {'fill': 'blue', 'fontWeight': 'bold'},
          '1': {'fill': 'blue', 'fontWeight': 'bold'},
          '2': {'fill': 'blue', 'fontWeight': 'bold', 'fontSize': 63},
          '4': {
            'fontFamily': 'Courier',
            'textDecoration': ' underline',
            'underline': true,
          },
          '5': {
            'fontFamily': 'Courier',
            'textDecoration': ' underline',
            'underline': true,
          },
          '6': {
            'fontFamily': 'Courier',
            'textDecoration': ' overline',
            'overline': true,
          },
          '7': {
            'fontFamily': 'Courier',
            'textDecoration': ' overline',
            'overline': true,
          },
          '8': {
            'fontFamily': 'Courier',
            'textDecoration': ' overline',
            'overline': true,
          },
        },
        '3': <String, dynamic>{
          '0': {'fill': '#666', 'textDecoration': 'line-through'},
          '1': {'fill': '#666', 'textDecoration': 'line-through'},
          '2': {'fill': '#666', 'textDecoration': 'line-through'},
          '3': {'fill': '#666', 'textDecoration': 'line-through'},
          '4': {'fill': '#666', 'textDecoration': 'line-through'},
          '7': {'textDecoration': ' underline', 'underline': true},
          '8': {'stroke': '#ff1e15', 'strokeWidth': 2},
          '9': {'stroke': '#ff1e15', 'strokeWidth': 2},
        },
      },
    };

/// TS `createTextBoxSubclass(fabric)` (`TestTextbox`).
class _TestTextbox extends Textbox {
  _TestTextbox(String text, Map<String, dynamic> opts)
      : super(text, {
          ...opts,
          'objectCaching': false,
        }) {
    // PORT NOTE: a TS class field initializer (`__calledInitDimensions = 0`)
    // runs after `super()` returns, discarding the count of the constructor's
    // own `initDimensions` call; Dart initializers run before the super
    // constructor, so the reset is explicit.
    calledInitDimensions = 0;
  }

  int calledInitDimensions = 0;

  @override
  void initDimensions() {
    super.initDimensions();
    if (initialized == true) calledInitDimensions++;
  }
}

/// #9889: a justified textbox with charSpacing and textBackgroundColor,
/// outlined in blue. The red background must end at the outline.
void _addCharSpacingBackgroundScene(Canvas canvas) {
  canvas.backgroundColor = 'white';
  final textbox = Textbox('ADD A BIG TEXT WITH SOME CHAR SPACING', {
    'left': 20,
    'top': 20,
    'originX': 'left',
    'originY': 'top',
    'width': 300,
    'fontSize': 28,
    'fontWeight': 'bold',
    'lineHeight': 1,
    'textAlign': 'justify',
    'charSpacing': 400,
    'textBackgroundColor': 'red',
  });
  canvas.add([
    textbox,
    Rect({
      'left': textbox.left,
      'top': textbox.top,
      'originX': 'left',
      'originY': 'top',
      'width': textbox.width,
      'height': textbox.height,
      'fill': '',
      'stroke': 'blue',
      'strokeWidth': 1,
    }),
  ]);
}

/// The `dragEventStub` object literal of the drag image cases: a partial
/// mock of `DragEvent` whose `dataTransfer.setDragImage` draws the image on
/// the lower canvas and resolves with its dataURL.
web.DragEvent _dragEventStub(Canvas canvas, Completer<String?> completer) {
  final dataTransfer = JSObject();
  dataTransfer['setDragImage'] = ((JSObject imageSource, JSAny? x, JSAny? y) {
    canvas.getContext().drawImage(imageSource, 0, 0);
    completer.complete(canvas.lowerCanvasEl!.toDataURL());
  }).toJS;
  final stub = JSObject();
  stub['clientX'] = 0.toJS;
  stub['clientY'] = 0.toJS;
  stub['dataTransfer'] = dataTransfer;
  stub['target'] = canvas.upperCanvasEl;
  return stub as web.DragEvent;
}

final List<RenderTestType> _cases = [
  RenderTestType(
    title:
        'Decorated text casts the same shadow with and without object caching',
    golden: 'textDecorationShadow.png',
    percentage: 0.005,
    size: [340, 270],
    renderFunction: (canvas) async {
      // #5364: each uncached text (right) must look like its cached twin (left)
      canvas.backgroundColor = 'white';
      final decorations = [
        {'underline': true},
        {'overline': true},
        {'linethrough': true},
      ];
      for (var row = 0; row < decorations.length; row++) {
        final decoration = decorations[row];
        final cachings = [true, false];
        for (var column = 0; column < cachings.length; column++) {
          final objectCaching = cachings[column];
          canvas.add([
            FabricText('Agyp', {
              'left': 20 + column * 170,
              'top': 15 + row * 85,
              'originX': 'left',
              'originY': 'top',
              'fontSize': 60,
              'fill': 'black',
              'objectCaching': objectCaching,
              ...decoration,
              'shadow': Shadow({
                'color': 'red',
                'offsetX': 6,
                'offsetY': 6,
              }),
            }),
          ]);
        }
      }
      canvas.renderAll();
      return null;
    },
  ),
  RenderTestType(
    title: 'Simple text test',
    golden: 'text1.png',
    percentage: 0.06,
    size: [300, 300],
    renderFunction: (canvas) async {
      FabricObject.ownDefaults['objectCaching'] = false;

      final text = FabricText('Kerning: VAVAWA', {
        'fontSize': 20,
        'objectCaching': false,
        'strokeWidth': 0,
      });

      final text2 = FabricText(
        'multi line\ntext\nwith lot of space on some lines',
        {
          'fontSize': 20,
          'objectCaching': false,
          'angle': 45,
          'top': 40,
          'left': 40,
          'strokeWidth': 0,
        },
      );

      final text3 = FabricText(
        'multi line\ntext\nwith lot of space on some lines',
        {
          'fontSize': 20,
          'objectCaching': false,
          'angle': -45,
          'top': 200,
          'left': 0,
          'textAlign': 'right',
          'strokeWidth': 0,
        },
      );

      canvas.add([text, text2, text3]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with trailing spaces',
    golden: 'text2.png',
    percentage: 0.06,
    size: [200, 200],
    renderFunction: (canvas) async {
      final text4 = FabricText(
        '2 spaces trailing  \nno trailing spance\n5 spaces trailing     ',
        {
          'fontSize': 20,
          'objectCaching': false,
          'top': 200,
          'left': 0,
          'textAlign': 'right',
          'strokeWidth': 0,
        },
      );
      text4.positionByLeftTop(Point(0, 200));

      final rect = Rect({
        'width': text4.width,
        'height': text4.height,
        'strokeWidth': 2,
        'stroke': 'blue',
        'fill': 'rgba(255, 255, 0, 0.4)',
        'top': text4.top,
        'left': text4.left,
      });
      rect.positionByLeftTop(Point(text4.left, text4.top));

      final text5 = FabricText(
        '  2 spaces both sides  \nno trailing spance\n     5 spaces both sides     ',
        {
          'fontSize': 20,
          'objectCaching': false,
          'top': 250,
          'angle': -90,
          'left': 200,
          'strokeWidth': 0,
        },
      );
      text5.positionByLeftTop(Point(200, 250));

      final rect2 = Rect({
        'width': text5.width,
        'height': text5.height,
        'strokeWidth': 2,
        'stroke': 'green',
        'fill': 'rgba(255, 0, 255, 0.4)',
        'top': text5.top,
        'left': text5.left,
        'angle': text5.angle,
      });
      rect2.positionByLeftTop(Point(text5.left, text5.top));

      final text = FabricText(
        'text with all decorations\nmultiline',
        {
          'underline': true,
          'overline': true,
          'linethrough': true,
          'fontSize': 30,
          'strokeWidth': 0,
        },
      );
      rect.positionByLeftTop(Point(0, 0));

      canvas.add([rect, text4, rect2, text5, text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with styles',
    golden: 'text3.png',
    percentage: 0.06,
    size: [200, 200],
    renderFunction: (canvas) async {
      final text = FabricText(
        'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
        _loremIpsumTextOpts,
      );
      text.positionByLeftTop(Point(0, 0));

      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text on a transformed canvas',
    golden: 'text4.png',
    percentage: 0.06,
    size: [200, 200],
    renderFunction: (canvas) async {
      final text = FabricText(
        'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
        {
          'fontSize': 30,
          'scaleX': 20,
          'scaleY': 30,
          'skewX': 30,
          'skewY': 15,
          'angle': 25,
        },
      );
      text.positionByLeftTop(Point(0, 0));

      final matrix = text.calcTransformMatrix();
      canvas.viewportTransform = util.invertTransform(matrix);
      canvas.viewportTransform[4] = 0;
      canvas.viewportTransform[5] = 0;

      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with strokeWidths',
    golden: 'text5.png',
    percentage: 0.15,
    disabled: true,
    size: [300, 300],
    renderFunction: (canvas) async {
      final text = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 2,
        'scaleY': 2,
        'fill': 'rgba(0,0,255,0.4)',
        'strokeWidth': 0,
      });
      text.positionByLeftTop(Point(0, 0));

      final text2 = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 3,
        'scaleY': 3,
        'fill': 'rgba(0,0,255,0.4)',
        'top': 10,
        'strokeWidth': 0,
      });
      text2.positionByLeftTop(Point(0, 10));

      final text3 = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 4,
        'scaleY': 4,
        'fill': 'rgba(0,0,255,0.4)',
        'top': 20,
        'strokeWidth': 0,
      });
      text3.positionByLeftTop(Point(0, 20));

      final text4 = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 5,
        'scaleY': 5,
        'fill': 'rgba(0,0,255,0.4)',
        'top': 30,
        'strokeWidth': 0,
      });
      text4.positionByLeftTop(Point(0, 30));

      final text5 = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 6,
        'scaleY': 6,
        'fill': 'rgba(0,0,255,0.4)',
        'top': 40,
        'strokeWidth': 0,
      });
      text5.positionByLeftTop(Point(0, 40));

      final text6 = FabricText('Scaling', {
        'fontSize': 10,
        'scaleX': 7,
        'scaleY': 7,
        'fill': 'rgba(0,0,255,0.4)',
        'top': 50,
        'strokeWidth': 0,
      });
      text6.positionByLeftTop(Point(0, 50));

      final text7 = FabricText('A', {
        'fontSize': 80,
        'scaleX': 1,
        'scaleY': 1,
        'fill': 'rgb(0,0,255)',
        'left': 190,
        'strokeWidth': 12,
        'stroke': 'rgba(255,0,0,0.2)',
      });
      text7.positionByLeftTop(Point(190, 0));

      final text8 = FabricText('A', {
        'fontSize': 65,
        'scaleX': 8,
        'scaleY': 8,
        'fill': 'rgb(0,0,255)',
        'top': -100,
        'left': -100,
        'strokeWidth': 12,
        'stroke': 'rgba(255,0,0,0.2)',
      });
      text8.positionByLeftTop(Point(-100, -100));

      canvas.add([text8, text, text2, text3, text4, text5, text6, text7]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with custom fonts',
    golden: 'text6.png',
    percentage: 0.06,
    disabled: 'browser',
    size: [200, 200],
    renderFunction: (canvas) async {
      final text = FabricText('regular', {
        'left': 0,
        'top': 0,
        'fontFamily': 'Ubuntu',
      });
      text.positionByLeftTop(Point(0, 0));
      canvas.add([text]);

      final text2 = FabricText('bold', {
        'left': 0,
        'top': 50,
        'fontFamily': 'Ubuntu',
        'fontWeight': 'bold',
      });
      text2.positionByLeftTop(Point(0, 50));

      canvas.add([text2]);

      final text3 = FabricText('italic', {
        'left': 0,
        'top': 100,
        'fontFamily': 'Ubuntu',
        'fontStyle': 'italic',
      });
      text3.positionByLeftTop(Point(0, 100));

      canvas.add([text3]);

      final text4 = FabricText('bold italic', {
        'left': 0,
        'top': 150,
        'fontFamily': 'Ubuntu',
        'fontWeight': 'bold',
        'fontStyle': 'italic',
      });
      text4.positionByLeftTop(Point(0, 150));

      canvas.add([text4]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text percentage gradient',
    golden: 'text7.png',
    percentage: 0.04,
    size: [350, 150],
    renderFunction: (canvas) async {
      final gradient = Gradient({
        'coords': {
          'x1': 0,
          'y1': 0,
          'x2': 1,
          'y2': 0,
        },
        'gradientUnits': 'percentage',
        'colorStops': [
          {
            'offset': 0,
            'color': 'red',
          },
          {
            'offset': 1,
            'color': 'blue',
          },
        ],
      });

      final text = FabricText(
        'PERCENT GRADIENT\nPERCENT GRADIENT\nPERCENT GRADIENT',
        {
          'left': 0,
          'top': 0,
          'fontSize': 32,
          'fill': gradient,
        },
      );
      text.positionByLeftTop(Point(0, 0));
      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with negative scaling',
    golden: 'text8.png',
    percentage: 0.06,
    disabled: true,
    size: [400, 150],
    renderFunction: (canvas) async {
      final text = FabricText('Scaling down', {
        'left': 10,
        'top': 10,
        'fill': 'red',
        'fontSize': 300,
        'scaleX': 0.2,
        'scaleY': 0.2,
      });
      text.positionByLeftTop(Point(10, 10));
      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with pattern and gradient',
    golden: 'text9.png',
    percentage: 0.1,
    size: [480, 190],
    renderFunction: (canvas) async {
      final canvasP = util.createCanvasElement();
      canvasP.width = 10;
      canvasP.height = 10;
      final ctx = canvasP.getContext('2d') as web.CanvasRenderingContext2D;
      ctx.fillStyle = 'blue'.toJS;
      ctx.fillRect(0, 0, 5, 5);
      ctx.fillStyle = 'red'.toJS;
      ctx.fillRect(5, 5, 5, 5);
      ctx.fillStyle = 'yellow'.toJS;
      ctx.fillRect(5, 0, 5, 5);
      ctx.fillStyle = 'purple'.toJS;
      ctx.fillRect(0, 5, 5, 5);

      final pattern = Pattern({
        'source': canvasP,
        'patternTransform': [1, 0.3, 0.6, 0.8, 0, 0],
      });

      final relGradient = Gradient({
        'coords': {
          'x1': 0,
          'y1': 0,
          'x2': 1,
          'y2': 0,
        },
        'gradientUnits': 'percentage',
        'colorStops': [
          {
            'offset': 0,
            'color': 'red',
          },
          {
            'offset': 1,
            'color': 'blue',
          },
        ],
      });

      final text = FabricText('TEST', {
        'left': 5,
        'top': 5,
        'fontSize': 180,
        'fontFamily': 'Arial',
        'paintFirst': 'stroke',
        'strokeWidth': 12,
        'strokeLineJoin': 'round',
        'strokeLineCap': 'round',
        'stroke': relGradient,
        'fill': pattern,
      });
      text.positionByLeftTop(Point(5, 5));
      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text on a path',
    golden: 'text10.png',
    percentage: 0.06,
    size: [220, 220],
    renderFunction: (canvas) async {
      final path = Path(
        'M5 100 a95,95 0 1,0 190,0 a95,95 0 1,0 -190,0 z',
        {
          'visible': false,
        },
      );

      final test = FabricText(
        'this is a long text we need to wrap around a shape. - BETA feature -',
        {
          'left': 10,
          'top': 10,
          'fontSize': 16,
          'fontFamily': 'Arial',
          'paintFirst': 'stroke',
          'strokeWidth': 4,
          'strokeLineJoin': 'round',
          'strokeLineCap': 'round',
          'fill': 'blue',
          'stroke': 'red',
          'path': path,
        },
      );
      test.positionByLeftTop(Point(10, 10));
      canvas.add([test]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text and underline color',
    golden: 'text11.png',
    percentage: 0.01,
    size: [350, 100],
    renderFunction: (canvas) async {
      final itext = FabricText('hello\nworld', {
        'left': 4,
        'top': 4,
        'fontFamily': 'Arial',
        'fill': 'purple',
        'lineHeight': 1.1,
        'styles': {
          '0': {
            '0': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '1': {
              'fill': 'blue',
              'underline': true,
              'linethrough': true,
            },
            '2': {
              'fill': 'blue',
              'underline': true,
              'linethrough': true,
            },
            '3': {
              'fill': 'yellow',
              'underline': true,
              'linethrough': true,
            },
          },
        },
      });
      itext.positionByLeftTop(Point(4, 4));
      final itext2 = FabricText('Version 4.2.0', {
        'left': 105,
        'top': 4,
        'fontFamily': 'Arial',
        'fill': 'blue',
        'lineHeight': 1.1,
        'styles': {
          '0': {
            '0': {
              'underline': true,
              'linethrough': true,
            },
            '1': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '2': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '3': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '4': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '5': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
            '6': {
              'fill': 'red',
              'underline': true,
              'linethrough': true,
            },
          },
        },
      });
      itext2.positionByLeftTop(Point(105, 4));
      canvas.add([itext]);
      canvas.add([itext2]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with direction RTL',
    golden: 'text12.png',
    percentage: 0.095,
    disabled: 'node',
    enableGLFiltering: false,
    size: [400, 150],
    renderFunction: (canvas) async {
      final text = await FabricText.fromObject(
        Map<String, dynamic>.from(_jsonParse(
          r'{"type":"IText","version":"4.4.0","left":1.28,"top":0.19,"width":740.57,"height":150.06,"fill":"#e38644","scaleX":0.48,"scaleY":0.48,"angle":0.2,"text":"השועל החום והזריז קופץ מעל הכלב העצלן\nהשועל החום והזר33יז  קופץ מעל הכל העצלן\nשלום עולם","fontWeight":"normal","fontFamily":"Arial","textAlign":"right","textBackgroundColor":"#d72323","direction":"rtl","styles":{"0":{"6":{"fill":"red"},"7":{"fill":"red"},"8":{"fill":"red","linethrough":true},"9":{"fill":"red","linethrough":true},"10":{"linethrough":true,"textBackgroundColor":"red"},"11":{"linethrough":true,"textBackgroundColor":"green"},"12":{"linethrough":true},"13":{"linethrough":true}},"1":{"8":{"underline":true},"9":{"underline":true},"10":{"underline":true},"11":{"underline":true},"12":{"underline":true},"13":{"underline":true,"fontSize":22},"14":{"underline":true,"fontSize":22},"15":{"underline":true,"fontSize":22},"16":{"underline":true,"fontSize":22},"17":{"fontSize":22},"18":{"fontSize":22},"19":{"fontSize":22},"20":{"fontSize":22},"21":{"fontSize":22},"22":{"fontSize":22,"textBackgroundColor":"blue"}}},"path":null}',
        ) as Map),
      );
      text.positionByLeftTop(Point(1.28, 0.19));
      canvas.add([text]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with direction RTL and underline, single render',
    golden: 'text13.png',
    percentage: 0.092,
    disabled: 'node',
    enableGLFiltering: false,
    size: [232, 255],
    renderFunction: (canvas) async {
      FabricObject.ownDefaults['objectCaching'] = false;
      canvas.backgroundColor = 'transparent';
      final text = await Textbox.fromObject(
        Map<String, dynamic>.from(_jsonParse(
          r'{"type":"Textbox","version":"4.5.0","left":0.94,"top":0.46,"width":231.02,"height":254.93,"scaleX":0.9,"scaleY":0.9,"angle":0.19,"text":"اگر شما یک طراح هستین و یا با طراحی های گرافیکی سروکار دارید.","fontFamily":"Arial","underline":true,"linethrough":true,"textAlign":"right","direction":"rtl","minWidth":20,"splitByGrapheme":false,"styles":{},"path":null}',
        ) as Map),
      );
      text.positionByLeftTop(Point(0.94, 0.46));
      canvas.add([text]);
      canvas.renderAll();
      return canvas.lowerCanvasEl!.toDataURL();
    },
  ),
  RenderTestType(
    title: 'Draggable text drag image',
    golden: 'drag-image.png',
    percentage: 0.01,
    disabled: 'node',
    enableGLFiltering: false,
    size: [110, 250],
    renderFunction: (canvas) {
      final completer = Completer<String?>();
      final text = Textbox(
        'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
        _loremIpsumTextOpts,
      );

      canvas.add([text]);

      final dragEventStub = _dragEventStub(canvas, completer);

      text.draggableTextDelegate.setDragImage(
        dragEventStub,
        (selectionStart: 3, selectionEnd: 20),
      );
      return completer.future;
    },
  ),
  RenderTestType(
    title: 'Draggable text drag image + vpt',
    golden: 'drag_image_vpt.png',
    percentage: 0.01,
    disabled: 'node',
    enableGLFiltering: false,
    size: [220, 250],
    renderFunction: (canvas) {
      final completer = Completer<String?>();
      final text = Textbox(
        'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
        _loremIpsumTextOpts,
      );
      canvas.add([text]);
      canvas.viewportTransform = [2, 0, 0, 1, 250, -250];
      final dragEventStub = _dragEventStub(canvas, completer);
      text.draggableTextDelegate.setDragImage(
        dragEventStub,
        (selectionStart: 3, selectionEnd: 20),
      );
      return completer.future;
    },
  ),
  RenderTestType(
    title: 'Draggable text drag image + vpt + retina',
    golden: 'drag_image_vpt.png',
    percentage: 0.01,
    disabled: 'node',
    enableGLFiltering: false,
    size: [220, 250],
    renderFunction: (canvas) {
      final completer = Completer<String?>();
      canvas.viewportTransform = [2, 0, 0, 1, 250, -250];
      canvas.enableRetinaScaling = true;

      final text = Textbox(
        'lorem ipsum\ndolor\nsit Amet2\nconsectgetur',
        _loremIpsumTextOpts,
      );

      canvas.add([text]);

      final dragEventStub = _dragEventStub(canvas, completer);
      text.draggableTextDelegate.setDragImage(
        dragEventStub,
        (selectionStart: 3, selectionEnd: 20),
      );
      return completer.future;
    },
  ),
  RenderTestType(
    title: 'Overlapping draggable text effects',
    golden: 'overlapping_draggable_text_effects.png',
    percentage: 0.05,
    disabled: 'node',
    size: [270, 120],
    renderFunction: (canvas) async {
      final source = IText('A draggable text\nSecond line');
      final target = Textbox('A draggable textbox, Second line', {
        'width': 200,
        'fill': 'red',
      });
      source.positionByLeftTop(Point(0, 0));
      target.positionByLeftTop(Point(20, 20));
      canvas.add([source, target]);
      canvas.setActiveObject(source);
      source.enterEditing();
      source.selectAll();

      // partial mock of TPointerEvent
      final mouseDown = JSObject()
        ..['clientX'] = 5.toJS
        ..['clientY'] = 5.toJS
        ..['target'] = canvas.upperCanvasEl;
      canvas.$onMouseDown(mouseDown as web.Event);

      // partial mock of DragEvent
      final dataTransfer = JSObject()
        ..['setData'] = (() {}).toJS
        ..['setDragImage'] = (() {}).toJS;
      final dragStartEvent = JSObject()
        ..['clientX'] = 5.toJS
        ..['clientY'] = 5.toJS
        ..['target'] = canvas.upperCanvasEl
        ..['preventDefault'] = (() {}).toJS
        ..['stopPropagation'] = (() {}).toJS
        ..['dataTransfer'] = dataTransfer;
      canvas.$onDragStart(dragStartEvent as web.DragEvent);

      // partial mock of DragEvent
      final dragOverEvent = JSObject()
        ..['clientX'] = 25.toJS
        ..['clientY'] = 25.toJS
        ..['target'] = canvas.upperCanvasEl
        ..['preventDefault'] = (() {}).toJS
        ..['stopPropagation'] = (() {}).toJS;
      canvas.$onDragOver(dragOverEvent as web.DragEvent);

      canvas.getContext().drawImage(canvas.upperCanvasEl, 0, 0);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text selection clearing edge cases: transform',
    golden: 'textSelectionClearing.png',
    percentage: 0.02,
    disabled: 'node',
    size: [200, 200],
    renderFunction: (canvas) async {
      canvas.backgroundColor = 'transparent';
      final text = _TestTextbox(
        'lorem ipsum dolor sit Amet consectgetur',
        {
          'width': 200,
          'centeredRotation': true,
        },
      );
      text.positionByLeftTop(Point(0, 0));
      canvas.add([text]);
      canvas.setActiveObject(text);
      text.enterEditing();
      text.selectAll();
      canvas.renderAll();
      text.rotate(90);
      text.scale(0.8);
      canvas.centerObject(text);
      canvas.renderAll();
      if (text.calledInitDimensions != 0) {
        throw StateError('initDimensions was not called');
      }
      canvas.getContext().drawImage(canvas.upperCanvasEl, 0, 0);
      return canvas.lowerCanvasEl!.toDataURL();
    },
  ),
  RenderTestType(
    title:
        'Text selection clearing edge cases: changing width, `initDimensions`',
    golden: 'textSelectionClearing2.png',
    percentage: 0.02,
    disabled: 'node',
    size: [200, 200],
    renderFunction: (canvas) async {
      final text = _TestTextbox('lorem ipsum dolor sit Amet sit Amet', {
        'width': 200,
      });
      canvas.add([text]);
      canvas.renderAll();
      canvas.setActiveObject(text);
      text.enterEditing();
      text.selectAll();

      // if (!canvas.contextTopDirty) {
      //   throw new Error(
      //     'Assertion failed: canvas.contextTopDirty should have been true after selectAll',
      //   );
      // }
      canvas.renderAll();

      text.width = 150;
      // _forceClearCache is a protected member
      text.$forceClearCache = true;
      canvas.renderAll();
      text.setPositionByOrigin(Point(0, 0), 'left', 'top');
      canvas.renderAll();

      if (text.calledInitDimensions != 1) {
        throw StateError(
          'Assertion failed: initDimensions was called '
          '${text.calledInitDimensions} times, expected 1',
        );
      }

      canvas.getContext().drawImage(canvas.upperCanvasEl, 0, 0);
      return canvas.lowerCanvasEl!.toDataURL();
    },
  ),
  RenderTestType(
    title: 'Text selection clearing edge cases: vpt',
    golden: 'textSelectionClearing3.png',
    percentage: 0.03,
    disabled: 'node',
    size: [200, 200],
    renderFunction: (canvas) async {
      final text = _TestTextbox(
        'lorem ipsum dolor sit Amet consectgetur',
        {
          'width': 200,
        },
      );
      text.positionByLeftTop(Point(0, 0));
      canvas.add([text]);
      canvas.setActiveObject(text);
      text.enterEditing();
      text.selectAll();
      canvas.renderAll();

      canvas.setViewportTransform([0.8, 0, 0, 1, 0, 0]);
      canvas.renderAll();

      if (text.calledInitDimensions != 0) {
        throw StateError(
          'Assertion failed: initDimensions was called '
          '${text.calledInitDimensions} times, expected 0',
        );
      }

      canvas.getContext().drawImage(canvas.upperCanvasEl, 0, 0);
      return canvas.lowerCanvasEl!.toDataURL();
    },
  ),
  RenderTestType(
    title: 'Text and varying decorations',
    golden: 'textDecorationChanges.png',
    percentage: 0.03,
    disabled: false,
    size: [500, 230],
    renderFunction: (canvas) async {
      final text2 = FabricText('abcdefOOO\nfghilmOOO', {
        'objectCaching': false,
        'fontFamily': 'Arial',
        'underline': true,
        'strokeWidth': 1,
        'stroke': 'orange',
        'linethrough': true,
        'fontSize': 30,
        'scaleX': 3,
        'scaleY': 3,
        'styles': {
          '0': {
            '0': {
              'fill': 'red',
              'textDecorationThickness': 90,
              'textDecorationColor': 'orange',
            },
            '1': {
              'fill': 'red',
              'textDecorationThickness': 90,
              'textDecorationColor': 'orange',
            },
            '2': {
              'fill': 'blue',
              'overline': true,
              'textDecorationThickness': 90,
              'textDecorationColor': 'purple',
            },
            '3': {
              'fill': 'blue',
              'overline': true,
              'textDecorationThickness': 140,
              'textDecorationColor': 'cyan',
            },
            '4': {
              'fill': 'green',
              'overline': true,
              'textDecorationThickness': 140,
            },
            '5': {
              'fill': 'green',
              'textDecorationThickness': 190,
              'textDecorationColor': 'black',
            },
            '6': {'fill': 'black', 'textDecorationThickness': 20},
            '7': {'fill': 'black', 'textDecorationThickness': 20},
            '8': {'fill': 'yellow', 'textDecorationThickness': 20},
          },
          '1': {
            '0': {
              'fill': 'red',
              'textDecorationThickness': 90,
              'textDecorationColor': 'orange',
            },
            '1': {
              'fill': 'red',
              'textDecorationThickness': 90,
              'textDecorationColor': 'orange',
            },
            '2': {
              'fill': 'blue',
              'overline': true,
              'textDecorationThickness': 90,
              'textDecorationColor': 'purple',
            },
            '3': {
              'fill': 'blue',
              'overline': true,
              'textDecorationThickness': 140,
              'textDecorationColor': 'cyan',
            },
            '4': {
              'fill': 'green',
              'overline': true,
              'textDecorationThickness': 140,
            },
            '5': {
              'fill': 'purple',
              'overline': true,
              'textDecorationThickness': 190,
              'textDecorationColor': 'black',
            },
          },
        },
      });
      text2.positionByLeftTop(Point(0, 0));
      canvas.add([text2]);
      return null;
    },
  ),
  RenderTestType(
    title: 'Text with edge case lineHeight values (0 and 0.01)',
    golden: 'textLineHeightEdgeCases.png',
    percentage: 0.03,
    size: [400, 300],
    renderFunction: (canvas) async {
      // overlaps letters because of small line height
      final text1 = Textbox('x\nd\ng\no', {
        'lineHeight': 0.01,
        'fill': 'blue',
        'fontSize': 60,
        'textBackgroundColor': 'rgba(255,0,0,0.1)',
      });
      text1.positionByLeftTop(Point(0, 5));

      // Reproducer of the bug: text with lineHeight 0 disappears
      // letters should also overlap
      final text2 = Textbox('x\nd\ng\no', {
        'lineHeight': 0,
        'fill': 'red',
        'fontSize': 60,
        'textBackgroundColor': 'rgba(0,255,0,0.1)',
      });
      text2.positionByLeftTop(Point(100, 5));

      // reference text with normal lineHeight for comparison
      final text3 = Textbox('x\nd\ng\no', {
        'lineHeight': 1.16,
        'fill': 'green',
        'fontSize': 60,
        'textBackgroundColor': 'rgba(0,255,255,0.1)',
      });
      text3.positionByLeftTop(Point(250, 5));

      final text4 = Textbox('x\nd\ng', {
        'lineHeight': 2.5,
        'fill': 'red',
        'fontSize': 60,
        'textBackgroundColor': 'rgba(0,255,0,0.1)',
      });
      text4.positionByLeftTop(Point(175, 5));

      final text5 = Textbox('o\no\no\no\no\no', {
        'lineHeight': 0,
        'fill': 'rgba(255,0,0,0.1)',
        'fontSize': 60,
        'textBackgroundColor': 'rgba(0,255,0,0.1)',
      });
      text5.positionByLeftTop(Point(0, 95));

      canvas.add([text1, text2, text3, text4, text5]);
      return null;
    },
  ),
  RenderTestType(
    title: 'RTL IText cursor positioned by click',
    golden: 'rtl_cursor_click.png',
    percentage: 0.05,
    disabled: 'node',
    size: [300, 80],
    renderFunction: (canvas) async {
      final text = IText('שלום עולם', {
        'direction': 'rtl',
        'textAlign': 'right',
        'fontFamily': 'Arial',
        'fontSize': 32,
      });
      text.positionByLeftTop(Point(0, 10));
      canvas.add([text]);
      canvas.setActiveObject(text);
      text.enterEditing();
      canvas.renderAll();

      // simulate a click at roughly the left half of the text
      // for RTL text this should place the cursor past the midpoint
      // (high charIndex), not at 0 as the bug caused
      // partial mock of TPointerEvent
      final click = JSObject()
        ..['clientX'] = _jsRound(text.width * 0.25).toJS
        ..['clientY'] = 26.toJS
        ..['target'] = canvas.upperCanvasEl;
      text.setCursorByClick(click as web.Event);
      canvas.renderAll();
      canvas.getContext().drawImage(canvas.upperCanvasEl, 0, 0);
      return canvas.lowerCanvasEl!.toDataURL();
    },
  ),
  RenderTestType(
    title: 'Text background with charSpacing stays inside the textbox',
    golden: 'textBackgroundCharSpacing.png',
    percentage: 0.01,
    size: [340, 170],
    renderFunction: (canvas) async {
      _addCharSpacingBackgroundScene(canvas);
      canvas.renderAll();
      return null;
    },
  ),
  RenderTestType(
    title: 'SVG text background with charSpacing stays inside the textbox',
    golden: 'textBackgroundCharSpacing.png',
    percentage: 0.01,
    size: [340, 170],
    disabled: 'node',
    renderFunction: (canvas) async {
      _addCharSpacingBackgroundScene(canvas);
      final image = await util.loadImage(
        'data:image/svg+xml,${Uri.encodeComponent(canvas.toSVG())}',
      );
      final el = util.createCanvasElement();
      el.width = canvas.width.toInt();
      el.height = canvas.height.toInt();
      (el.getContext('2d') as web.CanvasRenderingContext2D)
          .drawImage(image, 0, 0);
      return el.toDataURL();
    },
  ),
];

/// JS `Math.round`.
int _jsRound(num v) => (v + 0.5).floor();

/// JS `JSON.parse`.
Object? _jsonParse(String source) => jsonDecode(source);

final List<RenderTestType> textRenderingTests = [
  for (final testCase in _cases) testCase..snapshotSuffix = 'text',
];
