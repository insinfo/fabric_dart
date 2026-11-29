// fabric_dart benchmark — Dart side (compiled with `dart compile js`).
//
// MIRROR OF benchmark/web/js_bench.js: same scenarios, same parameters, same
// seeds and the same logical code, written against the Dart API. Any change
// here MUST be replicated there (and vice versa).
//
// Query parameters: `only=a1,b2` (scenario filter), `scale=0.5` (iteration
// multiplier), `dumps=1` (expose JSON/SVG strings for equivalence checks),
// `samples=1` (expose PNG data URLs of the sample renders).
// Output: `globalThis.__benchResults` (JSON string), `__benchSamples`,
// `__benchDumps`, `__benchError`, `__benchProgress`.
import 'dart:async';
import 'dart:convert';
import 'dart:js_interop';
import 'dart:js_interop_unsafe';
import 'dart:math' as math;

import 'package:fabric_dart/fabric_dart.dart';
import 'package:fabric_dart/filters.dart' as filters;
import 'package:fabric_dart/src/parser/typedefs.dart' show SVGParsingOutput;
import 'package:web/web.dart' as web;

// ---------------------------------------------------------------- constants
const int W = 1000;
const int H = 800;
const int SEED = 12345;
const List<String> COLORS = [
  '#e6194b', '#3cb44b', '#ffe119', '#4363d8', '#f58231', //
  '#911eb4', '#46f0f0', '#f032e6', '#bcf60c', '#fabebe',
];
const List<String> WORDS = [
  'lorem', 'ipsum', 'dolor', 'sit', 'amet', 'consectetur', 'adipiscing', //
  'elit', 'sed', 'do', 'eiusmod', 'tempor', 'incididunt', 'ut', 'labore',
  'et', 'dolore', 'magna', 'aliqua', 'fabric', 'canvas', 'dart',
  'benchmark', 'texto',
];
const List<String> SVG_ASSETS = ['car.svg', 'gold-logo.svg', 'clippath-7.svg'];
const int MOD = 1000000007;

// ---------------------------------------------------------------- utilities
/// Park–Miller minimal standard PRNG (exact in IEEE doubles, same as JS).
double Function() makeRng(int seed) {
  var s = seed % 2147483647;
  if (s <= 0) s += 2147483646;
  return () {
    s = (s * 16807) % 2147483647;
    return (s - 1) / 2147483646;
  };
}

/// Polynomial string hash mod 1e9+7 (exact in doubles, same as JS).
int hashString(String str) {
  var h = 0;
  for (var i = 0; i < str.length; i++) {
    h = (h * 31 + str.codeUnitAt(i)) % MOD;
  }
  return h;
}

int hashInts(List<int> list) {
  var h = 0;
  for (final v in list) {
    h = (h * 31 + v + 2) % MOD;
  }
  return h;
}

/// Hashes every [step]-th byte of an RGBA buffer.
int hashBytes(List<int> data, int step) {
  var h = 0;
  for (var i = 0; i < data.length; i += step) {
    h = (h * 31 + data[i]) % MOD;
  }
  return h;
}

/// Replaces the uid-based ids (`CLIPPATH_12`, `SVGID_3`...) so that the SVG
/// hash does not depend on how many objects were created before.
final RegExp _uidRe = RegExp(r'(CLIPPATH|SVGID|PATTERN|IMAGE)_\d+');
String normalizeSvg(String s) => s.replaceAllMapped(_uidRe, (m) => '${m[1]}_N');

double now() => web.window.performance.now();

String round3(num v) => ((v * 1000).round() / 1000).toStringAsFixed(3);

void maybeGc() {
  if (globalContext.has('gc')) globalContext.callMethod('gc'.toJS);
}

Future<void> yieldToEventLoop() {
  final c = Completer<void>();
  web.window.setTimeout((() => c.complete()).toJS, 0.toJS);
  return c.future;
}

web.HTMLCanvasElement newCanvasEl(int w, int h) {
  final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
  el.width = w;
  el.height = h;
  web.document.body!.append(el);
  return el;
}

/// Forces the GPU/raster work queued by canvas 2D calls to finish.
void flush(web.CanvasRenderingContext2D ctx) {
  ctx.getImageData(0, 0, 1, 1);
}

final Map<String, String> SAMPLES = {};
final Map<String, String> DUMPS = {};
late final bool wantSamples;
late final bool wantDumps;
late final bool forceGc;

// ---------------------------------------------------------------- objects
FabricObject makeObject(int i, double Function() rnd,
    [Map<String, dynamic> extra = const {}]) {
  final type = i % 7;
  final left = (rnd() * W).floor();
  final top = (rnd() * H).floor();
  final size = 10 + (rnd() * 50).floor();
  final angle = (rnd() * 360).floor();
  final fill = COLORS[(rnd() * 10).floor()];
  final stroke = COLORS[(rnd() * 10).floor()];
  final strokeWidth = 1 + (rnd() * 3).floor();
  final opacity = 0.5 + (rnd() * 50).floor() / 100;
  final common = <String, dynamic>{
    'left': left,
    'top': top,
    'angle': angle,
    'fill': fill,
    'stroke': stroke,
    'strokeWidth': strokeWidth,
    'opacity': opacity,
    ...extra,
  };
  switch (type) {
    case 0:
      return Rect({
        ...common,
        'width': size,
        'height': (size * 0.6).floor(),
        'rx': 3,
        'ry': 3,
      });
    case 1:
      return Circle({...common, 'radius': size / 2});
    case 2:
      return Ellipse({...common, 'rx': size / 2, 'ry': size / 3});
    case 3:
      return Triangle({...common, 'width': size, 'height': size});
    case 4:
      final n = 5 + (rnd() * 4).floor();
      final points = <Point>[];
      for (var k = 0; k < n; k++) {
        final x = (rnd() * size).floor();
        final y = (rnd() * size).floor();
        points.add(Point(x.toDouble(), y.toDouble()));
      }
      return Polygon(points, common);
    case 5:
      final v = <int>[];
      for (var k = 0; k < 10; k++) {
        v.add((rnd() * size).floor());
      }
      final d = 'M 0 0 L ${v[0]} ${v[1]} Q ${v[2]} ${v[3]} ${v[4]} ${v[5]} '
          'C ${v[6]} ${v[7]} ${v[8]} ${v[9]} ${v[0]} ${v[3]} Z';
      return Path(d, common);
    default:
      final fontSize = 12 + (rnd() * 12).floor();
      return FabricText(
          'Obj $i', {...common, 'stroke': null, 'fontSize': fontSize});
  }
}

List<FabricObject> makeObjects(int n, int seed,
    [Map<String, dynamic> extra = const {}]) {
  final rnd = makeRng(seed);
  final list = <FabricObject>[];
  for (var i = 0; i < n; i++) {
    list.add(makeObject(i, rnd, extra));
  }
  return list;
}

String objectsChecksum(List<FabricObject> objects) {
  var acc = 0.0;
  for (final o in objects) {
    acc += o.width + o.height;
  }
  return '${objects.length}:${round3(acc)}';
}

StaticCanvas newStaticCanvas([int w = W, int h = H]) {
  final el = newCanvasEl(w, h);
  return StaticCanvas(el, {
    'width': w,
    'height': h,
    'enableRetinaScaling': false,
    'renderOnAddRemove': false,
  });
}

Future<void> disposeCanvas(StaticCanvas canvas) async {
  final el = canvas.lowerCanvasEl;
  await canvas.dispose();
  el?.remove();
}

String makeText(double Function() rnd, int minLen) {
  final sb = StringBuffer();
  while (sb.length < minLen) {
    sb.write(WORDS[(rnd() * WORDS.length).floor()]);
    sb.write(rnd() < 0.08 ? '\n' : ' ');
  }
  return sb.toString().trim();
}

TextStyle makeStyles(String text) {
  final styles = <int, Map<int, Map<String, dynamic>>>{};
  final lines = text.split('\n');
  for (var l = 0; l < lines.length; l++) {
    final line = <int, Map<String, dynamic>>{};
    for (var c = 0; c < lines[l].length; c++) {
      if (c % 3 == 0) {
        line[c] = {'fill': COLORS[(l + c) % 10], 'fontSize': 12 + (c % 5) * 2};
      } else if (c % 3 == 1) {
        line[c] = {'fontWeight': 'bold'};
      }
    }
    styles[l] = line;
  }
  return styles;
}

// ---------------------------------------------------------------- harness
class Scenario {
  Scenario(this.id, this.name,
      {required this.warmup,
      required this.iters,
      required this.ops,
      required this.run,
      this.prepare,
      this.setup,
      this.teardown,
      this.finish,
      this.gc = true});
  final String id;
  final String name;
  final int warmup;
  final int iters;
  final int ops;

  /// Calls `gc()` before every iteration (see README: disabled where the
  /// forced full GC perturbs V8's optimized code, e.g. the filters).
  final bool gc;
  final FutureOr<void> Function(Map<String, dynamic> st)? prepare;
  final FutureOr<void> Function(Map<String, dynamic> st)? setup;
  final FutureOr<Object?> Function(Map<String, dynamic> st) run;
  final FutureOr<void> Function(Map<String, dynamic> st)? teardown;
  final FutureOr<Object?> Function(Map<String, dynamic> st, Object? last)?
      finish;
}

Future<Map<String, dynamic>> runScenario(Scenario s, double scale) async {
  final st = <String, dynamic>{};
  if (s.prepare != null) {
    final p = s.prepare!(st);
    if (p is Future) await p;
  }
  final warmup = math.max(1, (s.warmup * scale).round());
  final iters = math.max(3, (s.iters * scale).round());
  final samples = <double>[];
  Object? last;
  for (var i = 0; i < warmup + iters; i++) {
    if (s.setup != null) {
      final p = s.setup!(st);
      if (p is Future) await p;
    }
    if (s.gc && forceGc) maybeGc();
    final t0 = now();
    var r = s.run(st);
    if (r is Future) r = await r;
    final t1 = now();
    last = r;
    if (i >= warmup) samples.add(t1 - t0);
    if (i < warmup + iters - 1 && s.teardown != null) {
      final p = s.teardown!(st);
      if (p is Future) await p;
    }
    await yieldToEventLoop();
  }
  Object? check;
  if (s.finish != null) {
    check = s.finish!(st, last);
    if (check is Future) check = await check;
  }
  if (s.teardown != null) {
    final p = s.teardown!(st);
    if (p is Future) await p;
  }
  return {
    'id': s.id,
    'name': s.name,
    'ops': s.ops,
    'warmup': warmup,
    'gc': s.gc && forceGc,
    'samples': samples,
    'check': check,
  };
}

// ---------------------------------------------------------------- scenarios
List<Scenario> buildScenarios() {
  final list = <Scenario>[];

  // a. create + add
  for (final n in [1000, 5000]) {
    list.add(Scenario('a_create_$n', 'create+add $n mixed objects',
        warmup: 3,
        iters: n == 1000 ? 15 : 8,
        ops: n,
        setup: (st) {
          st['canvas'] = newStaticCanvas();
        },
        run: (st) {
          final canvas = st['canvas'] as StaticCanvas;
          canvas.add(makeObjects(n, SEED));
          return null;
        },
        finish: (st, _) {
          return objectsChecksum((st['canvas'] as StaticCanvas).getObjects());
        },
        teardown: (st) => disposeCanvas(st['canvas'] as StaticCanvas)));
  }

  // b. renderAll
  for (final n in [1000, 5000]) {
    for (final cached in [false, true]) {
      final id = 'b_render_${n}_${cached ? 'cache' : 'nocache'}';
      list.add(Scenario(id,
          'renderAll $n objects (${cached ? 'objectCaching default' : 'objectCaching false'})',
          warmup: 3, iters: n == 1000 ? 20 : 10, ops: 1, prepare: (st) {
        final canvas = newStaticCanvas();
        canvas.add(makeObjects(
            n, SEED, cached ? const {} : const {'objectCaching': false}));
        st['canvas'] = canvas;
      }, run: (st) {
        final canvas = st['canvas'] as StaticCanvas;
        canvas.renderAll();
        flush(canvas.getContext());
        return null;
      }, finish: (st, _) async {
        final canvas = st['canvas'] as StaticCanvas;
        if (wantSamples && n == 1000) {
          SAMPLES[id] = canvas.lowerCanvasEl!.toDataURL('image/png');
        }
        final data = canvas.getContext().getImageData(0, 0, W, H).data.toDart;
        final check =
            '${canvas.getObjects().length}:px${hashBytes(data, 4099)}';
        await disposeCanvas(canvas);
        return check;
      }));
    }
  }

  // c. hit test
  Future<void> prepareHit(Map<String, dynamic> st) async {
    final el = newCanvasEl(W, H);
    final canvas = Canvas(el, {
      'width': W,
      'height': H,
      'enableRetinaScaling': false,
      'renderOnAddRemove': false,
    });
    final objects = makeObjects(1000, SEED);
    canvas.add(objects);
    canvas.renderAll();
    final index = <FabricObject, int>{};
    for (var i = 0; i < objects.length; i++) {
      index[objects[i]] = i;
    }
    final rect = canvas.upperCanvasEl.getBoundingClientRect();
    final rnd = makeRng(SEED + 1);
    final events = <web.MouseEvent>[];
    for (var i = 0; i < 10000; i++) {
      final x = rect.left + (rnd() * W).floor();
      final y = rect.top + (rnd() * H).floor();
      events.add(web.MouseEvent('mousemove',
          web.MouseEventInit(clientX: x.floor(), clientY: y.floor())));
    }
    st['canvas'] = canvas;
    st['index'] = index;
    st['events'] = events;
  }

  list.add(Scenario('c_findTarget', 'findTarget 10000 points / 1000 objects',
      warmup: 3, iters: 10, ops: 10000, prepare: prepareHit, run: (st) {
    final canvas = st['canvas'] as Canvas;
    final events = st['events'] as List<web.MouseEvent>;
    final out = <FabricObject?>[];
    for (final e in events) {
      out.add(canvas.findTarget(e).target);
    }
    return out;
  }, finish: (st, last) async {
    final index = st['index'] as Map<FabricObject, int>;
    final ids = <int>[];
    var hits = 0;
    for (final t in last as List<FabricObject?>) {
      final i = t == null ? -1 : (index[t] ?? -2);
      if (i >= 0) hits++;
      ids.add(i);
    }
    await disposeCanvas(st['canvas'] as Canvas);
    return 'hits$hits:h${hashInts(ids)}';
  }));

  list.add(Scenario('c_getScenePoint', 'getScenePoint 10000 points',
      warmup: 3, iters: 10, ops: 10000, prepare: prepareHit, run: (st) {
    final canvas = st['canvas'] as Canvas;
    final events = st['events'] as List<web.MouseEvent>;
    var acc = 0.0;
    for (final e in events) {
      final p = canvas.getScenePoint(e);
      acc += p.x + p.y;
    }
    return acc;
  }, finish: (st, last) async {
    await disposeCanvas(st['canvas'] as Canvas);
    return round3(last as double);
  }));

  // d. serialization
  void prepareSer(Map<String, dynamic> st) {
    final canvas = newStaticCanvas();
    canvas.add(makeObjects(1000, SEED));
    st['canvas'] = canvas;
  }

  list.add(Scenario('d_toObject', 'canvas.toObject() 1000 objects',
      warmup: 3, iters: 15, ops: 1000, prepare: prepareSer, run: (st) {
    return (st['canvas'] as StaticCanvas).toObject();
  }, finish: (st, last) async {
    final objects = (last as Map)['objects'] as List;
    await disposeCanvas(st['canvas'] as StaticCanvas);
    return 'objects${objects.length}';
  }));

  list.add(Scenario('d_toJSON', 'jsonEncode(canvas.toJSON()) 1000 objects',
      warmup: 3, iters: 15, ops: 1000, prepare: prepareSer, run: (st) {
    return jsonEncode((st['canvas'] as StaticCanvas).toJSON());
  }, finish: (st, last) async {
    final json = last as String;
    if (wantDumps) DUMPS['d_toJSON'] = json;
    await disposeCanvas(st['canvas'] as StaticCanvas);
    return 'len${json.length}:h${hashString(json)}';
  }));

  list.add(Scenario('d_loadFromJSON', 'loadFromJSON 1000 objects',
      warmup: 3,
      iters: 10,
      ops: 1000,
      prepare: (st) async {
        prepareSer(st);
        st['json'] = jsonEncode((st['canvas'] as StaticCanvas).toJSON());
        await disposeCanvas(st['canvas'] as StaticCanvas);
      },
      setup: (st) {
        st['target'] = newStaticCanvas();
      },
      run: (st) {
        return (st['target'] as StaticCanvas)
            .loadFromJSON(st['json'] as String);
      },
      finish: (st, _) {
        final target = st['target'] as StaticCanvas;
        final again = jsonEncode(target.toJSON());
        final json = st['json'] as String;
        return 'objects${target.getObjects().length}:roundtrip${again == json}:h${hashString(again)}';
      },
      teardown: (st) => disposeCanvas(st['target'] as StaticCanvas)));

  // e. SVG
  Future<String> fetchText(String url) async {
    final res = await web.window.fetch(url.toJS).toDart;
    return (await res.text().toDart).toDart;
  }

  for (final asset in SVG_ASSETS) {
    final key = asset.replaceAll('.svg', '');
    list.add(Scenario('e_loadSVG_$key', 'loadSVGFromString $asset',
        warmup: 2, iters: 8, ops: 1, prepare: (st) async {
      st['svg'] = await fetchText('/test/visual/assets/$asset');
    }, run: (st) {
      return loadSVGFromString(st['svg'] as String);
    }, finish: (st, last) {
      final out = last as SVGParsingOutput;
      final objects = out.objects.whereType<FabricObject>().toList();
      return 'objects${objects.length}/${out.objects.length}:${objectsChecksum(objects)}';
    }));

    list.add(Scenario('e_toSVG_$key', 'canvas.toSVG() of $asset',
        warmup: 2, iters: 8, ops: 1, prepare: (st) async {
      final svg = await fetchText('/test/visual/assets/$asset');
      final out = await loadSVGFromString(svg);
      final canvas = newStaticCanvas();
      canvas.add(out.objects.whereType<FabricObject>().toList());
      st['canvas'] = canvas;
    }, run: (st) {
      return (st['canvas'] as StaticCanvas).toSVG();
    }, finish: (st, last) async {
      final svg = normalizeSvg(last as String);
      if (wantDumps) DUMPS['e_toSVG_$key'] = svg;
      await disposeCanvas(st['canvas'] as StaticCanvas);
      return 'len${svg.length}:h${hashString(svg)}';
    }));
  }

  // f. text
  List<String> makeTexts(int n, int seed) {
    final rnd = makeRng(seed);
    return [for (var i = 0; i < n; i++) makeText(rnd, 200)];
  }

  List<FabricObject> makeTextboxes(List<String> texts) {
    final out = <FabricObject>[];
    for (var i = 0; i < texts.length; i++) {
      out.add(Textbox(texts[i], {
        'left': (i % 10) * 100,
        'top': (i ~/ 10) * 40,
        'width': 250,
        'fontSize': 14,
        'fontFamily': 'Arial',
        'objectCaching': false,
      }));
    }
    return out;
  }

  List<FabricObject> makeITexts(List<String> texts, List<TextStyle> styles) {
    final out = <FabricObject>[];
    for (var i = 0; i < texts.length; i++) {
      out.add(IText(texts[i], {
        'left': (i % 10) * 100,
        'top': (i ~/ 10) * 80,
        'fontSize': 14,
        'fontFamily': 'Arial',
        'styles': styles[i],
        'objectCaching': false,
      }));
    }
    return out;
  }

  String textChecksum(List<FabricObject> objects) {
    var lines = 0;
    var acc = 0.0;
    for (final o in objects) {
      lines += (o as FabricText).textLines.length;
      acc += o.width + o.height;
    }
    return 'lines$lines:${round3(acc)}';
  }

  list.add(
      Scenario('f_textbox_create', 'create 200 Textbox (~200 chars, wrapping)',
          warmup: 2,
          iters: 10,
          ops: 200,
          prepare: (st) {
            st['texts'] = makeTexts(200, SEED + 2);
          },
          run: (st) {
            cache.clearFontCache();
            return makeTextboxes(st['texts'] as List<String>);
          },
          finish: (st, last) => textChecksum(last as List<FabricObject>)));

  list.add(Scenario('f_textbox_render', 'renderAll 200 Textbox (no cache)',
      warmup: 2, iters: 10, ops: 1, prepare: (st) {
    final canvas = newStaticCanvas();
    canvas.add(makeTextboxes(makeTexts(200, SEED + 2)));
    st['canvas'] = canvas;
  }, run: (st) {
    final canvas = st['canvas'] as StaticCanvas;
    canvas.renderAll();
    flush(canvas.getContext());
    return null;
  }, finish: (st, _) async {
    final canvas = st['canvas'] as StaticCanvas;
    if (wantSamples) {
      SAMPLES['f_textbox_render'] =
          canvas.lowerCanvasEl!.toDataURL('image/png');
    }
    final check = textChecksum(canvas.getObjects());
    await disposeCanvas(canvas);
    return check;
  }));

  list.add(
      Scenario('f_itext_styles_create', 'create 100 IText with per-char styles',
          warmup: 2,
          iters: 10,
          ops: 100,
          prepare: (st) {
            st['texts'] = makeTexts(100, SEED + 3);
          },
          setup: (st) {
            st['styles'] = [
              for (final t in st['texts'] as List<String>) makeStyles(t)
            ];
          },
          run: (st) {
            cache.clearFontCache();
            return makeITexts(
                st['texts'] as List<String>, st['styles'] as List<TextStyle>);
          },
          finish: (st, last) => textChecksum(last as List<FabricObject>)));

  list.add(Scenario(
      'f_itext_styles_render', 'renderAll 100 styled IText (no cache)',
      warmup: 2, iters: 10, ops: 1, prepare: (st) {
    final texts = makeTexts(100, SEED + 3);
    final canvas = newStaticCanvas();
    canvas.add(makeITexts(texts, [for (final t in texts) makeStyles(t)]));
    st['canvas'] = canvas;
  }, run: (st) {
    final canvas = st['canvas'] as StaticCanvas;
    canvas.renderAll();
    flush(canvas.getContext());
    return null;
  }, finish: (st, _) async {
    final canvas = st['canvas'] as StaticCanvas;
    if (wantSamples) {
      SAMPLES['f_itext_styles_render'] =
          canvas.lowerCanvasEl!.toDataURL('image/png');
    }
    final check = textChecksum(canvas.getObjects());
    await disposeCanvas(canvas);
    return check;
  }));

  // g. geometry
  void prepareGeo(Map<String, dynamic> st) {
    final canvas = newStaticCanvas();
    final objects = makeObjects(1000, SEED);
    canvas.add(objects);
    final rnd = makeRng(SEED + 4);
    final pairs = <int>[];
    for (var i = 0; i < 10000; i++) {
      pairs.add((rnd() * 1000).floor());
      pairs.add((rnd() * 1000).floor());
    }
    st['canvas'] = canvas;
    st['objects'] = objects;
    st['pairs'] = pairs;
  }

  list.add(Scenario('g_setCoords_bbox', 'setCoords + getBoundingRect x1000',
      warmup: 3, iters: 20, ops: 1000, prepare: prepareGeo, run: (st) {
    var acc = 0.0;
    for (final o in st['objects'] as List<FabricObject>) {
      o.setCoords();
      final bb = o.getBoundingRect();
      acc += bb.left + bb.top + bb.width + bb.height;
    }
    return acc;
  }, finish: (st, last) async {
    await disposeCanvas(st['canvas'] as StaticCanvas);
    return round3(last as double);
  }));

  list.add(Scenario('g_intersects', 'intersectsWithObject 10000 pairs',
      warmup: 3, iters: 20, ops: 10000, prepare: prepareGeo, run: (st) {
    final objects = st['objects'] as List<FabricObject>;
    final pairs = st['pairs'] as List<int>;
    var count = 0;
    for (var i = 0; i < pairs.length; i += 2) {
      if (objects[pairs[i]].intersectsWithObject(objects[pairs[i + 1]])) {
        count++;
      }
    }
    return count;
  }, finish: (st, last) async {
    await disposeCanvas(st['canvas'] as StaticCanvas);
    return 'intersections$last';
  }));

  // h. filters (2D backend)
  list.add(Scenario(
      'h_filters_2d', 'applyFilters Grayscale+Brightness+Convolute 1000x1000',
      warmup: 2, iters: 8, ops: 1, gc: false, prepare: (st) {
    config.configure({'enableGLFiltering': false});
    setFilterBackend(Canvas2dFilterBackend());
    final el = web.document.createElement('canvas') as web.HTMLCanvasElement;
    el.width = 1000;
    el.height = 1000;
    final ctx = el.getContext('2d') as web.CanvasRenderingContext2D;
    ctx.fillStyle = '#ffffff'.toJS;
    ctx.fillRect(0, 0, 1000, 1000);
    final rnd = makeRng(SEED + 5);
    for (var i = 0; i < 300; i++) {
      ctx.fillStyle = COLORS[(rnd() * 10).floor()].toJS;
      ctx.fillRect((rnd() * 1000).floor(), (rnd() * 1000).floor(),
          10 + (rnd() * 200).floor(), 10 + (rnd() * 200).floor());
    }
    final img = FabricImage(el);
    img.filters = <filters.BaseFilter>[
      filters.Grayscale(),
      filters.Brightness({'brightness': 0.05}),
      filters.Convolute({
        'matrix': [0, -1, 0, -1, 5, -1, 0, -1, 0]
      }),
    ];
    st['img'] = img;
  }, run: (st) {
    (st['img'] as FabricImage).applyFilters();
    return null;
  }, finish: (st, _) {
    final out =
        (st['img'] as FabricImage).getElement() as web.HTMLCanvasElement;
    final ctx = out.getContext('2d') as web.CanvasRenderingContext2D;
    final data = ctx.getImageData(0, 0, out.width, out.height).data.toDart;
    if (wantSamples) SAMPLES['h_filters_2d'] = out.toDataURL('image/png');
    return '${out.width}x${out.height}:px${hashBytes(data, 101)}';
  }));

  return list;
}

// ---------------------------------------------------------------- main
Future<void> main() async {
  final params = Uri.base.queryParameters;
  final only =
      (params['only'] ?? '').split(',').where((s) => s.isNotEmpty).toSet();
  final scale = double.tryParse(params['scale'] ?? '') ?? 1.0;
  wantSamples = params['samples'] == '1';
  wantDumps = params['dumps'] == '1';
  forceGc = params['gc'] != '0';
  // `wait=1`: wait for `globalThis.__benchGo` (set by run.dart once the CPU
  // profiler is attached, see `--profile`).
  if (params['wait'] == '1') {
    while (!globalContext.has('__benchGo')) {
      await yieldToEventLoop();
    }
  }
  try {
    final results = <Map<String, dynamic>>[];
    for (final s in buildScenarios()) {
      if (only.isNotEmpty && !only.any((o) => s.id.startsWith(o))) continue;
      globalContext['__benchProgress'] = s.id.toJS;
      await yieldToEventLoop();
      results.add(await runScenario(s, scale));
    }
    globalContext['__benchSamples'] = jsonEncode(SAMPLES).toJS;
    globalContext['__benchDumps'] = jsonEncode(DUMPS).toJS;
    globalContext['__benchResults'] = jsonEncode({
      'impl': 'dart',
      'version': VERSION,
      'userAgent': web.window.navigator.userAgent,
      'scenarios': results,
    }).toJS;
  } catch (e, st) {
    globalContext['__benchError'] = '$e\n$st'.toJS;
  }
}
