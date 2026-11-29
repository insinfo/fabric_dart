@TestOn('browser')
library;

import 'dart:js_interop';

import 'package:fabric_dart/ruler.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

// This file never imports ruler_css.dart: like ruler.js, no CSS is applied.

web.HTMLElement _createContainer() {
  final container = web.document.createElement('div') as web.HTMLElement;
  container.id = 'stage';
  container.style.cssText =
      'position:fixed;left:30px;top:20px;width:500px;height:400px;';
  web.document.body!.append(container);
  return container;
}

void _mouse(web.EventTarget target, String type, {int x = 0, int y = 0}) {
  target.dispatchEvent(web.MouseEvent(
      type,
      web.MouseEventInit(
          bubbles: true, cancelable: true, clientX: x, clientY: y)));
}

List<web.HTMLElement> _all(web.Element root, String selector) {
  final list = root.querySelectorAll(selector);
  return [
    for (var i = 0; i < list.length; i++) list.item(i)! as web.HTMLElement
  ];
}

/// Whether the canvas has any non transparent pixel.
bool _hasInk(web.HTMLCanvasElement canvas) {
  final ctx = canvas.getContext('2d')! as web.CanvasRenderingContext2D;
  final data = ctx.getImageData(0, 0, canvas.width, canvas.height).data.toDart;
  for (var i = 3; i < data.length; i += 4) {
    if (data[i] != 0) return true;
  }
  return false;
}

void main() {
  late web.HTMLElement container;
  late Ruler ruler;

  Ruler create({
    num rulerHeight = 15,
    List<String>? sides,
    List<String>? cornerSides,
    bool enableMouseTracking = true,
    bool enableToolTip = true,
  }) =>
      ruler = Ruler(RulerOptions(
        container: container,
        rulerHeight: rulerHeight,
        fontFamily: 'arial',
        fontSize: '7px',
        strokeStyle: 'black',
        lineWidth: 1,
        sides: sides,
        cornerSides: cornerSides,
        enableMouseTracking: enableMouseTracking,
        enableToolTip: enableToolTip,
      ));

  web.HTMLElement wrapper() =>
      container.querySelector('.rul_wrapper')! as web.HTMLElement;

  web.HTMLCanvasElement rulerCanvas(String side) =>
      container.querySelector('.rul_align_$side')! as web.HTMLCanvasElement;

  setUp(() {
    container = _createContainer();
  });

  tearDown(() {
    container.remove();
  });

  test('default options', () {
    final o = RulerOptions(container: container);
    expect(o.rulerHeight, 15);
    expect(o.fontFamily, 'arial');
    expect(o.fontSize, '8px');
    expect(o.strokeStyle, 'gray');
    expect(o.sides, ['top', 'left']);
    expect(o.cornerSides, ['TL']);
    expect(o.lineWidth, 1);
    expect(o.enableMouseTracking, isTrue);
    expect(o.enableToolTip, isTrue);
    expect(Ruler.VERTICAL, 1);
    expect(Ruler.HORIZONTAL, 2);
  });

  test('creates the wrapper, the rulers, the corner and the trackers', () {
    final stylesBefore = web.document.querySelectorAll('style').length;
    create();
    expect(web.document.querySelectorAll('style').length, stylesBefore,
        reason: 'no CSS is injected');

    final w = wrapper();
    expect(w.parentElement, container);
    expect(w.className, ' rul_wrapper');

    final top = rulerCanvas('top');
    expect(top.className, ' rul_ruler rul_ruler_Horizontal rul_align_top');
    expect(top.width, w.offsetWidth * 4);
    expect(top.height, 15);
    expect(top.style.left, '0px');
    expect(ruler.api.rulers['top']!.orgPos, 0);
    expect(ruler.api.rulers['top']!.dimension, Ruler.HORIZONTAL);

    final left = rulerCanvas('left');
    expect(left.classList.contains('rul_ruler_Vertical'), isTrue);
    expect(left.style.left, '0px');
    expect(left.style.top, '-16px');
    expect(left.style.transform, 'rotate(90deg)');
    expect(left.style.transformOrigin, '0px 100%');
    expect(ruler.api.rulers['left']!.orgPos, -16);
    expect(ruler.api.rulers['left']!.dimension, Ruler.VERTICAL);
    expect(ruler.api.rulers['left']!.getThickness(), 15);
    expect(ruler.api.rulers['left']!.getLength(), w.offsetWidth * 4);

    final corners = _all(w, '.rul_corner');
    expect(corners, hasLength(1));
    expect(corners.single.classList.contains('rul_cornerTL'), isTrue);
    expect(corners.single.title, 'Clear Guide lines');
    expect(corners.single.style.width, '16px');
    expect(corners.single.style.height, '15px');

    final trackers = _all(container, '.rul_tracker');
    expect(trackers, hasLength(2));
    expect(trackers[0].parentElement, container);
    expect(trackers[0].style.height, '15px'); // horizontal ruler tracker
    expect(trackers[1].style.width, '15px'); // vertical ruler tracker

    // the ruler draws ticks
    expect(_hasInk(top), isTrue);
  });

  test('custom sides / corners, no mouse tracking', () {
    create(
        sides: ['top'],
        cornerSides: ['tl', 'BR'],
        enableMouseTracking: false,
        rulerHeight: 20);
    expect(container.querySelector('.rul_align_left'), isNull);
    expect(rulerCanvas('top').height, 20);
    expect(_all(container, '.rul_tracker'), isEmpty);
    final corners = _all(wrapper(), '.rul_corner');
    expect(corners.map((c) => c.classList.contains('rul_cornerTL')),
        [true, false]);
    expect(corners[1].classList.contains('rul_cornerBR'), isTrue);
    expect(corners[0].style.width, '21px');
    // destroy does not throw without trackers
    ruler.api.destroy();
    expect(container.querySelector('.rul_wrapper'), isNull);
  });

  test('mouse tracking follows the mouse', () {
    create();
    _mouse(container, 'mousemove', x: 130, y: 220);
    final trackers = _all(container, '.rul_tracker');
    expect(trackers[0].style.left, '100px'); // 130 - 30
    expect(trackers[1].style.top, '200px'); // 220 - 20
  });

  test('setGuides / getGuides round trip and the corner clears them', () {
    create();
    ruler.api.setGuides(const [
      RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL),
      RulerGuide(posX: 50, posY: 0, dimension: Ruler.VERTICAL),
    ]);
    final lines = _all(wrapper(), '.rul_line');
    expect(lines, hasLength(2));
    expect(lines[0].style.top, '115px');
    expect(lines[1].style.left, '65px');
    final guides = ruler.api.getGuides();
    expect(guides[0].posY, 100);
    expect(guides[1].posX, 50);
    expect(guides[1].dimension, Ruler.VERTICAL);

    ruler.api.setGuides(null);
    expect(ruler.api.getGuides(), hasLength(2));

    _mouse(wrapper().querySelector('.rul_corner')!, 'mousedown');
    expect(_all(wrapper(), '.rul_line'), isEmpty);
    expect(ruler.api.getGuides(), isEmpty);
  });

  test('clearGuides, toggleGuideVisibility, toggleRulerVisibility', () {
    create();
    ruler.api.setGuides(const [
      RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL),
    ]);
    final line = wrapper().querySelector('.rul_line')! as web.HTMLElement;
    ruler.api.toggleGuideVisibility(false);
    expect(line.style.display, 'none');
    ruler.api.toggleGuideVisibility(true);
    expect(line.style.display, 'block');

    ruler.api.toggleRulerVisibility(false);
    expect(wrapper().style.display, 'none');
    expect(_all(container, '.rul_tracker').map((t) => t.style.display),
        ['none', 'none']);
    ruler.api.toggleRulerVisibility(true);
    expect(wrapper().style.display, 'block');

    ruler.api.clearGuides();
    expect(line.parentNode, isNull);
    expect(ruler.api.getGuides(), isEmpty);
  });

  test('setScale rescales the guides and getGuides', () {
    create();
    ruler.api.setGuides(const [
      RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL),
      RulerGuide(posX: 200, posY: 0, dimension: Ruler.VERTICAL),
    ]);
    ruler.api.setScale(2);
    final lines = _all(wrapper(), '.rul_line');
    expect(lines[0].style.top, '65.5px'); // (115 - 16) / 2 + 16
    expect(lines[1].style.left, '115.5px'); // (215 - 16) / 2 + 16
    expect(ruler.api.guideLines[0].curScale(), 2);
    expect(ruler.api.rulers['top']!.getScale(), 2);
    final guides = ruler.api.getGuides();
    expect(guides[0].posY, 100); // (65 - 15) * 2
    expect(guides[1].posX, 200); // (115 - 15) * 2

    // setGuides uses the current scale
    ruler.api.clearGuides();
    ruler.api.setGuides(
        const [RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL)]);
    expect(wrapper().querySelector('.rul_line')!.getAttribute('style'),
        contains('top: 65px'));
  });

  test('setSpace redraws the points (nothing below 0.21)', () {
    create();
    final top = rulerCanvas('top');
    ruler.api.setSpace(0.2);
    expect(_hasInk(top), isFalse);
    ruler.api.setSpace(1.5);
    expect(_hasInk(top), isTrue);
    // tick at x = 15 * 1.5 = 15 (i = 10 * 1.5) → column 16, rows 8..14
    final ctx = top.getContext('2d')! as web.CanvasRenderingContext2D;
    final tick = ctx.getImageData(16, 10, 1, 3).data.toDart;
    expect(tick[3], isNonZero);
    final gap = ctx.getImageData(9, 10, 1, 3).data.toDart;
    expect(gap[3], 0);
  });

  test('setPos moves the rulers and the guides', () {
    create();
    ruler.api.setGuides(const [
      RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL),
      RulerGuide(posX: 50, posY: 0, dimension: Ruler.VERTICAL),
    ]);
    ruler.api.setPos(x: 10, y: 20);
    expect(rulerCanvas('top').style.left, '10px');
    expect(rulerCanvas('left').style.top, '4px'); // -16 + 20
    final lines = _all(wrapper(), '.rul_line');
    expect(lines[0].style.top, '135px'); // 115 + 20
    expect(lines[1].style.left, '75px'); // 65 + 10
    expect(ruler.api.guideLines[0].curPosDelta(), 20);
    final guides = ruler.api.getGuides();
    expect(guides[0].posY, 100);
    expect(guides[1].posX, 50);
  });

  test('destroy removes everything and the listeners', () {
    create();
    ruler.api.setGuides(
        const [RulerGuide(posX: 0, posY: 100, dimension: Ruler.HORIZONTAL)]);
    ruler.api.destroy();
    expect(container.children.length, 0);
    // the trackers are not updated anymore
    _mouse(container, 'mousemove', x: 100, y: 100);
    expect(container.children.length, 0);
  });

  group('RulerUtils', () {
    test('pixelize / addClasss / removeClasss', () {
      expect(RulerUtils.pixelize(15), '15px');
      expect(RulerUtils.pixelize(15.5), '15.5px');
      expect(RulerUtils.pixelize(double.nan), 'NaNpx');
      final el = web.document.createElement('div');
      RulerUtils.addClasss(el, ['a', 'b']);
      RulerUtils.addClasss(el, 'c');
      expect(el.className, ' a b c');
      RulerUtils.removeClasss(el, ['b']);
      expect(el.className, ' a  c');
      final p = web.document.createElement('div');
      final first = web.document.createElement('span');
      p.append(first);
      final x = web.document.createElement('i');
      RulerUtils.prependChild(p, x);
      expect(p.firstChild, x);
    });
  });
}
