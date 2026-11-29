// fabric_dart benchmark — JS side (upstream fabric.js 7.5.0-beta.1 build,
// test/assets/upstream_fabric/index.min.js → globalThis.fabric).
//
// MIRROR OF benchmark/web/dart_bench.dart: same scenarios, same parameters,
// same seeds and the same logical code. Any change here MUST be replicated
// there (and vice versa). See dart_bench.dart for the query parameters.
(function () {
  'use strict';
  const fabric = globalThis.fabric;

  // -------------------------------------------------------------- constants
  const W = 1000;
  const H = 800;
  const SEED = 12345;
  const COLORS = [
    '#e6194b', '#3cb44b', '#ffe119', '#4363d8', '#f58231',
    '#911eb4', '#46f0f0', '#f032e6', '#bcf60c', '#fabebe',
  ];
  const WORDS = [
    'lorem', 'ipsum', 'dolor', 'sit', 'amet', 'consectetur', 'adipiscing',
    'elit', 'sed', 'do', 'eiusmod', 'tempor', 'incididunt', 'ut', 'labore',
    'et', 'dolore', 'magna', 'aliqua', 'fabric', 'canvas', 'dart',
    'benchmark', 'texto',
  ];
  const SVG_ASSETS = ['car.svg', 'gold-logo.svg', 'clippath-7.svg'];
  const MOD = 1000000007;

  // -------------------------------------------------------------- utilities
  function makeRng(seed) {
    let s = seed % 2147483647;
    if (s <= 0) s += 2147483646;
    return () => {
      s = (s * 16807) % 2147483647;
      return (s - 1) / 2147483646;
    };
  }

  function hashString(str) {
    let h = 0;
    for (let i = 0; i < str.length; i++) {
      h = (h * 31 + str.charCodeAt(i)) % MOD;
    }
    return h;
  }

  function hashInts(list) {
    let h = 0;
    for (const v of list) {
      h = (h * 31 + v + 2) % MOD;
    }
    return h;
  }

  function hashBytes(data, step) {
    let h = 0;
    for (let i = 0; i < data.length; i += step) {
      h = (h * 31 + data[i]) % MOD;
    }
    return h;
  }

  const uidRe = /(CLIPPATH|SVGID|PATTERN|IMAGE)_\d+/g;
  const normalizeSvg = (s) => s.replace(uidRe, '$1_N');

  const now = () => performance.now();

  const round3 = (v) => (Math.round(v * 1000) / 1000).toFixed(3);

  function maybeGc() {
    if (typeof globalThis.gc === 'function') globalThis.gc();
  }

  const yieldToEventLoop = () => new Promise((r) => setTimeout(r, 0));

  function newCanvasEl(w, h) {
    const el = document.createElement('canvas');
    el.width = w;
    el.height = h;
    document.body.append(el);
    return el;
  }

  function flush(ctx) {
    ctx.getImageData(0, 0, 1, 1);
  }

  const SAMPLES = {};
  const DUMPS = {};
  let wantSamples = false;
  let wantDumps = false;
  let forceGc = true;

  // -------------------------------------------------------------- objects
  function makeObject(i, rnd, extra = {}) {
    const type = i % 7;
    const left = Math.floor(rnd() * W);
    const top = Math.floor(rnd() * H);
    const size = 10 + Math.floor(rnd() * 50);
    const angle = Math.floor(rnd() * 360);
    const fill = COLORS[Math.floor(rnd() * 10)];
    const stroke = COLORS[Math.floor(rnd() * 10)];
    const strokeWidth = 1 + Math.floor(rnd() * 3);
    const opacity = 0.5 + Math.floor(rnd() * 50) / 100;
    const common = {
      left: left,
      top: top,
      angle: angle,
      fill: fill,
      stroke: stroke,
      strokeWidth: strokeWidth,
      opacity: opacity,
      ...extra,
    };
    switch (type) {
      case 0:
        return new fabric.Rect({
          ...common,
          width: size,
          height: Math.floor(size * 0.6),
          rx: 3,
          ry: 3,
        });
      case 1:
        return new fabric.Circle({ ...common, radius: size / 2 });
      case 2:
        return new fabric.Ellipse({ ...common, rx: size / 2, ry: size / 3 });
      case 3:
        return new fabric.Triangle({ ...common, width: size, height: size });
      case 4: {
        const n = 5 + Math.floor(rnd() * 4);
        const points = [];
        for (let k = 0; k < n; k++) {
          const x = Math.floor(rnd() * size);
          const y = Math.floor(rnd() * size);
          points.push(new fabric.Point(x, y));
        }
        return new fabric.Polygon(points, common);
      }
      case 5: {
        const v = [];
        for (let k = 0; k < 10; k++) {
          v.push(Math.floor(rnd() * size));
        }
        const d =
          `M 0 0 L ${v[0]} ${v[1]} Q ${v[2]} ${v[3]} ${v[4]} ${v[5]} ` +
          `C ${v[6]} ${v[7]} ${v[8]} ${v[9]} ${v[0]} ${v[3]} Z`;
        return new fabric.Path(d, common);
      }
      default: {
        const fontSize = 12 + Math.floor(rnd() * 12);
        return new fabric.FabricText(`Obj ${i}`, {
          ...common,
          stroke: null,
          fontSize: fontSize,
        });
      }
    }
  }

  function makeObjects(n, seed, extra = {}) {
    const rnd = makeRng(seed);
    const list = [];
    for (let i = 0; i < n; i++) {
      list.push(makeObject(i, rnd, extra));
    }
    return list;
  }

  function objectsChecksum(objects) {
    let acc = 0;
    for (const o of objects) {
      acc += o.width + o.height;
    }
    return `${objects.length}:${round3(acc)}`;
  }

  function newStaticCanvas(w = W, h = H) {
    const el = newCanvasEl(w, h);
    return new fabric.StaticCanvas(el, {
      width: w,
      height: h,
      enableRetinaScaling: false,
      renderOnAddRemove: false,
    });
  }

  async function disposeCanvas(canvas) {
    const el = canvas.lowerCanvasEl;
    await canvas.dispose();
    if (el) el.remove();
  }

  function makeText(rnd, minLen) {
    let s = '';
    while (s.length < minLen) {
      s += WORDS[Math.floor(rnd() * WORDS.length)];
      s += rnd() < 0.08 ? '\n' : ' ';
    }
    return s.trim();
  }

  function makeStyles(text) {
    const styles = {};
    const lines = text.split('\n');
    for (let l = 0; l < lines.length; l++) {
      const line = {};
      for (let c = 0; c < lines[l].length; c++) {
        if (c % 3 === 0) {
          line[c] = { fill: COLORS[(l + c) % 10], fontSize: 12 + (c % 5) * 2 };
        } else if (c % 3 === 1) {
          line[c] = { fontWeight: 'bold' };
        }
      }
      styles[l] = line;
    }
    return styles;
  }

  // -------------------------------------------------------------- harness
  const isPromise = (r) => r != null && typeof r.then === 'function';

  async function runScenario(s, scale) {
    const st = {};
    if (s.prepare) {
      const p = s.prepare(st);
      if (isPromise(p)) await p;
    }
    const warmup = Math.max(1, Math.round(s.warmup * scale));
    const iters = Math.max(3, Math.round(s.iters * scale));
    const samples = [];
    let last;
    for (let i = 0; i < warmup + iters; i++) {
      if (s.setup) {
        const p = s.setup(st);
        if (isPromise(p)) await p;
      }
      if (s.gc !== false && forceGc) maybeGc();
      const t0 = now();
      let r = s.run(st);
      if (isPromise(r)) r = await r;
      const t1 = now();
      last = r;
      if (i >= warmup) samples.push(t1 - t0);
      if (i < warmup + iters - 1 && s.teardown) {
        const p = s.teardown(st);
        if (isPromise(p)) await p;
      }
      await yieldToEventLoop();
    }
    let check = null;
    if (s.finish) {
      check = s.finish(st, last);
      if (isPromise(check)) check = await check;
    }
    if (s.teardown) {
      const p = s.teardown(st);
      if (isPromise(p)) await p;
    }
    return {
      id: s.id,
      name: s.name,
      ops: s.ops,
      warmup: warmup,
      gc: s.gc !== false && forceGc,
      samples: samples,
      check: check,
    };
  }

  // -------------------------------------------------------------- scenarios
  function buildScenarios() {
    const list = [];

    // a. create + add
    for (const n of [1000, 5000]) {
      list.push({
        id: `a_create_${n}`,
        name: `create+add ${n} mixed objects`,
        warmup: 3,
        iters: n === 1000 ? 15 : 8,
        ops: n,
        setup: (st) => {
          st.canvas = newStaticCanvas();
        },
        run: (st) => {
          st.canvas.add(...makeObjects(n, SEED));
          return null;
        },
        finish: (st) => objectsChecksum(st.canvas.getObjects()),
        teardown: (st) => disposeCanvas(st.canvas),
      });
    }

    // b. renderAll
    for (const n of [1000, 5000]) {
      for (const cached of [false, true]) {
        const id = `b_render_${n}_${cached ? 'cache' : 'nocache'}`;
        list.push({
          id: id,
          name: `renderAll ${n} objects (${cached ? 'objectCaching default' : 'objectCaching false'})`,
          warmup: 3,
          iters: n === 1000 ? 20 : 10,
          ops: 1,
          prepare: (st) => {
            const canvas = newStaticCanvas();
            canvas.add(
              ...makeObjects(n, SEED, cached ? {} : { objectCaching: false }),
            );
            st.canvas = canvas;
          },
          run: (st) => {
            st.canvas.renderAll();
            flush(st.canvas.getContext());
            return null;
          },
          finish: async (st) => {
            const canvas = st.canvas;
            if (wantSamples && n === 1000) {
              SAMPLES[id] = canvas.lowerCanvasEl.toDataURL('image/png');
            }
            const data = canvas.getContext().getImageData(0, 0, W, H).data;
            const check = `${canvas.getObjects().length}:px${hashBytes(data, 4099)}`;
            await disposeCanvas(canvas);
            return check;
          },
        });
      }
    }

    // c. hit test
    async function prepareHit(st) {
      const el = newCanvasEl(W, H);
      const canvas = new fabric.Canvas(el, {
        width: W,
        height: H,
        enableRetinaScaling: false,
        renderOnAddRemove: false,
      });
      const objects = makeObjects(1000, SEED);
      canvas.add(...objects);
      canvas.renderAll();
      const index = new Map();
      for (let i = 0; i < objects.length; i++) {
        index.set(objects[i], i);
      }
      const rect = canvas.upperCanvasEl.getBoundingClientRect();
      const rnd = makeRng(SEED + 1);
      const events = [];
      for (let i = 0; i < 10000; i++) {
        const x = rect.left + Math.floor(rnd() * W);
        const y = rect.top + Math.floor(rnd() * H);
        events.push(
          new MouseEvent('mousemove', {
            clientX: Math.floor(x),
            clientY: Math.floor(y),
          }),
        );
      }
      st.canvas = canvas;
      st.index = index;
      st.events = events;
    }

    list.push({
      id: 'c_findTarget',
      name: 'findTarget 10000 points / 1000 objects',
      warmup: 3,
      iters: 10,
      ops: 10000,
      prepare: prepareHit,
      run: (st) => {
        const canvas = st.canvas;
        const out = [];
        for (const e of st.events) {
          out.push(canvas.findTarget(e).target);
        }
        return out;
      },
      finish: async (st, last) => {
        const ids = [];
        let hits = 0;
        for (const t of last) {
          const i = t == null ? -1 : (st.index.get(t) ?? -2);
          if (i >= 0) hits++;
          ids.push(i);
        }
        await disposeCanvas(st.canvas);
        return `hits${hits}:h${hashInts(ids)}`;
      },
    });

    list.push({
      id: 'c_getScenePoint',
      name: 'getScenePoint 10000 points',
      warmup: 3,
      iters: 10,
      ops: 10000,
      prepare: prepareHit,
      run: (st) => {
        const canvas = st.canvas;
        let acc = 0;
        for (const e of st.events) {
          const p = canvas.getScenePoint(e);
          acc += p.x + p.y;
        }
        return acc;
      },
      finish: async (st, last) => {
        await disposeCanvas(st.canvas);
        return round3(last);
      },
    });

    // d. serialization
    function prepareSer(st) {
      const canvas = newStaticCanvas();
      canvas.add(...makeObjects(1000, SEED));
      st.canvas = canvas;
    }

    list.push({
      id: 'd_toObject',
      name: 'canvas.toObject() 1000 objects',
      warmup: 3,
      iters: 15,
      ops: 1000,
      prepare: prepareSer,
      run: (st) => st.canvas.toObject(),
      finish: async (st, last) => {
        const objects = last.objects;
        await disposeCanvas(st.canvas);
        return `objects${objects.length}`;
      },
    });

    list.push({
      id: 'd_toJSON',
      name: 'jsonEncode(canvas.toJSON()) 1000 objects',
      warmup: 3,
      iters: 15,
      ops: 1000,
      prepare: prepareSer,
      run: (st) => JSON.stringify(st.canvas.toJSON()),
      finish: async (st, last) => {
        const json = last;
        if (wantDumps) DUMPS.d_toJSON = json;
        await disposeCanvas(st.canvas);
        return `len${json.length}:h${hashString(json)}`;
      },
    });

    list.push({
      id: 'd_loadFromJSON',
      name: 'loadFromJSON 1000 objects',
      warmup: 3,
      iters: 10,
      ops: 1000,
      prepare: async (st) => {
        prepareSer(st);
        st.json = JSON.stringify(st.canvas.toJSON());
        await disposeCanvas(st.canvas);
      },
      setup: (st) => {
        st.target = newStaticCanvas();
      },
      run: (st) => st.target.loadFromJSON(st.json),
      finish: (st) => {
        const target = st.target;
        const again = JSON.stringify(target.toJSON());
        return `objects${target.getObjects().length}:roundtrip${again === st.json}:h${hashString(again)}`;
      },
      teardown: (st) => disposeCanvas(st.target),
    });

    // e. SVG
    async function fetchText(url) {
      const res = await fetch(url);
      return res.text();
    }

    for (const asset of SVG_ASSETS) {
      const key = asset.replace('.svg', '');
      list.push({
        id: `e_loadSVG_${key}`,
        name: `loadSVGFromString ${asset}`,
        warmup: 2,
        iters: 8,
        ops: 1,
        prepare: async (st) => {
          st.svg = await fetchText(`/test/visual/assets/${asset}`);
        },
        run: (st) => fabric.loadSVGFromString(st.svg),
        finish: (st, last) => {
          const objects = last.objects.filter((o) => o != null);
          return `objects${objects.length}/${last.objects.length}:${objectsChecksum(objects)}`;
        },
      });

      list.push({
        id: `e_toSVG_${key}`,
        name: `canvas.toSVG() of ${asset}`,
        warmup: 2,
        iters: 8,
        ops: 1,
        prepare: async (st) => {
          const svg = await fetchText(`/test/visual/assets/${asset}`);
          const out = await fabric.loadSVGFromString(svg);
          const canvas = newStaticCanvas();
          canvas.add(...out.objects.filter((o) => o != null));
          st.canvas = canvas;
        },
        run: (st) => st.canvas.toSVG(),
        finish: async (st, last) => {
          const svg = normalizeSvg(last);
          if (wantDumps) DUMPS[`e_toSVG_${key}`] = svg;
          await disposeCanvas(st.canvas);
          return `len${svg.length}:h${hashString(svg)}`;
        },
      });
    }

    // f. text
    function makeTexts(n, seed) {
      const rnd = makeRng(seed);
      const out = [];
      for (let i = 0; i < n; i++) out.push(makeText(rnd, 200));
      return out;
    }

    function makeTextboxes(texts) {
      const out = [];
      for (let i = 0; i < texts.length; i++) {
        out.push(
          new fabric.Textbox(texts[i], {
            left: (i % 10) * 100,
            top: Math.floor(i / 10) * 40,
            width: 250,
            fontSize: 14,
            fontFamily: 'Arial',
            objectCaching: false,
          }),
        );
      }
      return out;
    }

    function makeITexts(texts, styles) {
      const out = [];
      for (let i = 0; i < texts.length; i++) {
        out.push(
          new fabric.IText(texts[i], {
            left: (i % 10) * 100,
            top: Math.floor(i / 10) * 80,
            fontSize: 14,
            fontFamily: 'Arial',
            styles: styles[i],
            objectCaching: false,
          }),
        );
      }
      return out;
    }

    function textChecksum(objects) {
      let lines = 0;
      let acc = 0;
      for (const o of objects) {
        lines += o.textLines.length;
        acc += o.width + o.height;
      }
      return `lines${lines}:${round3(acc)}`;
    }

    list.push({
      id: 'f_textbox_create',
      name: 'create 200 Textbox (~200 chars, wrapping)',
      warmup: 2,
      iters: 10,
      ops: 200,
      prepare: (st) => {
        st.texts = makeTexts(200, SEED + 2);
      },
      run: (st) => {
        fabric.cache.clearFontCache();
        return makeTextboxes(st.texts);
      },
      finish: (st, last) => textChecksum(last),
    });

    list.push({
      id: 'f_textbox_render',
      name: 'renderAll 200 Textbox (no cache)',
      warmup: 2,
      iters: 10,
      ops: 1,
      prepare: (st) => {
        const canvas = newStaticCanvas();
        canvas.add(...makeTextboxes(makeTexts(200, SEED + 2)));
        st.canvas = canvas;
      },
      run: (st) => {
        st.canvas.renderAll();
        flush(st.canvas.getContext());
        return null;
      },
      finish: async (st) => {
        const canvas = st.canvas;
        if (wantSamples) {
          SAMPLES.f_textbox_render = canvas.lowerCanvasEl.toDataURL('image/png');
        }
        const check = textChecksum(canvas.getObjects());
        await disposeCanvas(canvas);
        return check;
      },
    });

    list.push({
      id: 'f_itext_styles_create',
      name: 'create 100 IText with per-char styles',
      warmup: 2,
      iters: 10,
      ops: 100,
      prepare: (st) => {
        st.texts = makeTexts(100, SEED + 3);
      },
      setup: (st) => {
        st.styles = st.texts.map((t) => makeStyles(t));
      },
      run: (st) => {
        fabric.cache.clearFontCache();
        return makeITexts(st.texts, st.styles);
      },
      finish: (st, last) => textChecksum(last),
    });

    list.push({
      id: 'f_itext_styles_render',
      name: 'renderAll 100 styled IText (no cache)',
      warmup: 2,
      iters: 10,
      ops: 1,
      prepare: (st) => {
        const texts = makeTexts(100, SEED + 3);
        const canvas = newStaticCanvas();
        canvas.add(...makeITexts(texts, texts.map((t) => makeStyles(t))));
        st.canvas = canvas;
      },
      run: (st) => {
        st.canvas.renderAll();
        flush(st.canvas.getContext());
        return null;
      },
      finish: async (st) => {
        const canvas = st.canvas;
        if (wantSamples) {
          SAMPLES.f_itext_styles_render =
            canvas.lowerCanvasEl.toDataURL('image/png');
        }
        const check = textChecksum(canvas.getObjects());
        await disposeCanvas(canvas);
        return check;
      },
    });

    // g. geometry
    function prepareGeo(st) {
      const canvas = newStaticCanvas();
      const objects = makeObjects(1000, SEED);
      canvas.add(...objects);
      const rnd = makeRng(SEED + 4);
      const pairs = [];
      for (let i = 0; i < 10000; i++) {
        pairs.push(Math.floor(rnd() * 1000));
        pairs.push(Math.floor(rnd() * 1000));
      }
      st.canvas = canvas;
      st.objects = objects;
      st.pairs = pairs;
    }

    list.push({
      id: 'g_setCoords_bbox',
      name: 'setCoords + getBoundingRect x1000',
      warmup: 3,
      iters: 20,
      ops: 1000,
      prepare: prepareGeo,
      run: (st) => {
        let acc = 0;
        for (const o of st.objects) {
          o.setCoords();
          const bb = o.getBoundingRect();
          acc += bb.left + bb.top + bb.width + bb.height;
        }
        return acc;
      },
      finish: async (st, last) => {
        await disposeCanvas(st.canvas);
        return round3(last);
      },
    });

    list.push({
      id: 'g_intersects',
      name: 'intersectsWithObject 10000 pairs',
      warmup: 3,
      iters: 20,
      ops: 10000,
      prepare: prepareGeo,
      run: (st) => {
        const objects = st.objects;
        const pairs = st.pairs;
        let count = 0;
        for (let i = 0; i < pairs.length; i += 2) {
          if (objects[pairs[i]].intersectsWithObject(objects[pairs[i + 1]])) {
            count++;
          }
        }
        return count;
      },
      finish: async (st, last) => {
        await disposeCanvas(st.canvas);
        return `intersections${last}`;
      },
    });

    // h. filters (2D backend)
    list.push({
      id: 'h_filters_2d',
      name: 'applyFilters Grayscale+Brightness+Convolute 1000x1000',
      warmup: 2,
      iters: 8,
      ops: 1,
      gc: false,
      prepare: (st) => {
        fabric.config.configure({ enableGLFiltering: false });
        fabric.setFilterBackend(new fabric.Canvas2dFilterBackend());
        const el = document.createElement('canvas');
        el.width = 1000;
        el.height = 1000;
        const ctx = el.getContext('2d');
        ctx.fillStyle = '#ffffff';
        ctx.fillRect(0, 0, 1000, 1000);
        const rnd = makeRng(SEED + 5);
        for (let i = 0; i < 300; i++) {
          ctx.fillStyle = COLORS[Math.floor(rnd() * 10)];
          ctx.fillRect(
            Math.floor(rnd() * 1000),
            Math.floor(rnd() * 1000),
            10 + Math.floor(rnd() * 200),
            10 + Math.floor(rnd() * 200),
          );
        }
        const img = new fabric.FabricImage(el);
        img.filters = [
          new fabric.filters.Grayscale(),
          new fabric.filters.Brightness({ brightness: 0.05 }),
          new fabric.filters.Convolute({
            matrix: [0, -1, 0, -1, 5, -1, 0, -1, 0],
          }),
        ];
        st.img = img;
      },
      run: (st) => {
        st.img.applyFilters();
        return null;
      },
      finish: (st) => {
        const out = st.img.getElement();
        const ctx = out.getContext('2d');
        const data = ctx.getImageData(0, 0, out.width, out.height).data;
        if (wantSamples) SAMPLES.h_filters_2d = out.toDataURL('image/png');
        return `${out.width}x${out.height}:px${hashBytes(data, 101)}`;
      },
    });

    return list;
  }

  // -------------------------------------------------------------- main
  async function main() {
    const params = new URLSearchParams(location.search);
    const only = new Set(
      (params.get('only') || '').split(',').filter((s) => s.length > 0),
    );
    const scale = parseFloat(params.get('scale') || '') || 1.0;
    wantSamples = params.get('samples') === '1';
    wantDumps = params.get('dumps') === '1';
    forceGc = params.get('gc') !== '0';
    if (params.get('wait') === '1') {
      while (globalThis.__benchGo === undefined) {
        await yieldToEventLoop();
      }
    }
    try {
      const results = [];
      for (const s of buildScenarios()) {
        if (only.size > 0 && ![...only].some((o) => s.id.startsWith(o))) {
          continue;
        }
        globalThis.__benchProgress = s.id;
        await yieldToEventLoop();
        results.push(await runScenario(s, scale));
      }
      globalThis.__benchSamples = JSON.stringify(SAMPLES);
      globalThis.__benchDumps = JSON.stringify(DUMPS);
      globalThis.__benchResults = JSON.stringify({
        impl: 'js',
        version: fabric.version,
        userAgent: navigator.userAgent,
        scenarios: results,
      });
    } catch (e) {
      globalThis.__benchError = `${e}\n${e && e.stack}`;
    }
  }

  main();
})();
