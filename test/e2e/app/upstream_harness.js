// DIAGNOSTIC ONLY (golden policy, doc/E2E_PLAN.md). Runs in the BROWSER with
// the upstream fabric.js UMD build (`globalThis.fabric`).
//
// JS port of packages/e2e/tests/test.ts plus the same bridge and built-in
// commands as test/e2e/app/test.dart, so a Dart spec body (CanvasUtil,
// ObjectUtil, page.call) runs unchanged against upstream fabric.js through
// `upstreamTest` (test/e2e/support/e2e.dart). The test's app is the TS
// `index.ts` with types stripped, using the globals defined here
// (`beforeAll`, `before`, `after`, `afterAll`, `registerCommand`,
// `registerCanvasCommand`, `registerObjectCommand`) and `fabric.*`.
(() => {
  const canvasMap = (window.canvasMap = new Map());
  const objectMap = (window.objectMap = new Map());
  const setupTasks = [];
  const teardownTasks = [];
  const commands = new Map();

  globalThis.getAssetName = (name) => `/test/visual/assets/${name}`;
  globalThis.getFixtureName = (name) => `/test/fixtures/${name}`;
  globalThis.getAsset = async (name) =>
    (await fetch(globalThis.getAssetName(name))).text();
  globalThis.getImage = (fabric, filename) =>
    new Promise((resolve, reject) => {
      const img = fabric.getFabricDocument().createElement('img');
      img.onload = () => {
        img.onerror = null;
        img.onload = null;
        resolve(img);
      };
      img.onerror = (err) => {
        img.onerror = null;
        img.onload = null;
        reject(err);
      };
      img.src = globalThis.getFixtureName(filename);
    });

  const canvasFor = (selector) => {
    const canvas = canvasMap.get(document.querySelector(selector));
    if (!canvas) throw new Error(`No fabric canvas for "${selector}"`);
    return canvas;
  };
  const objectFor = (id) => {
    const object = objectMap.get(id);
    if (!object) throw new Error(`Unknown object id "${id}"`);
    return object;
  };

  const before = (globalThis.before = (selector, cb) => {
    const task = Promise.resolve().then(async () => {
      const el = document.querySelector(selector);
      const { canvas, objects = {} } = await cb(el);
      canvasMap.set(el, canvas);
      Object.entries(objects).forEach(([key, value]) => {
        if (objectMap.has(key)) {
          throw new Error(
            `Object identifiers must be unique: ${key} is already defined`,
          );
        }
        objectMap.set(key, value);
      });
    });
    task.catch(() => {});
    setupTasks.push(task);
  });
  globalThis.beforeAll = (cb, options = {}) =>
    before('#canvas', async (el) => {
      const canvas = new fabric.Canvas(el, options);
      const objects = (await cb(canvas)) || {};
      return { canvas, objects };
    });
  const after = (globalThis.after = (selector, cb) =>
    teardownTasks.push(() => cb(canvasFor(selector))));
  globalThis.afterAll = (cb) => after('#canvas', cb);

  const registerCommand = (globalThis.registerCommand = (name, handler) => {
    if (commands.has(name)) throw new Error(`Command "${name}" exists`);
    commands.set(name, handler);
  });
  const registerCanvasCommand = (globalThis.registerCanvasCommand = (
    name,
    handler,
  ) =>
    registerCommand(name, (args) =>
      handler(canvasFor(args.$selector ?? '#canvas'), args),
    ));
  const registerObjectCommand = (globalThis.registerObjectCommand = (
    name,
    handler,
  ) => registerCommand(name, (args) => handler(objectFor(args.$objectId), args)));

  // built-ins (utils/CanvasUtil.ts, ObjectUtil.ts, TextUtil.ts)
  registerCanvasCommand('renderAll', (canvas) => {
    canvas.renderAll();
  });
  registerCommand('makeBoundingBoxFromPoints', ({ points }) =>
    fabric.util.makeBoundingBoxFromPoints(points),
  );
  registerObjectCommand('getObjectCenter', (object) =>
    object.getCenterPoint().transform(object.canvas.viewportTransform),
  );
  registerObjectCommand('getObjectCoords', (object) => object.getCoords());
  registerObjectCommand(
    'getObjectControlPoint',
    (object, { controlName }) => object.oCoords[controlName],
  );
  registerObjectCommand('positionByLeftTop', (object, { point }) => {
    object.positionByLeftTop(new fabric.Point(point));
    object.setCoords();
    object.canvas?.renderAll();
  });
  registerObjectCommand(
    'setPositionByOrigin',
    (object, { point, originX, originY }) => {
      object.setPositionByOrigin(new fabric.Point(point), originX, originY);
      object.setCoords();
      object.canvas?.renderAll();
    },
  );
  registerObjectCommand('snapshotProperties', (object, { keys }) =>
    Object.fromEntries(keys.map((key) => [key, object[key]])),
  );
  registerObjectCommand('getCanvasCursorPositionAt', (object, { index }) => {
    const { left, top, topOffset, leftOffset } = object._getCursorBoundaries(
      index,
      true,
    );
    return new fabric.Point(left + leftOffset + 10, top + topOffset + 10).transform(
      object.calcTransformMatrix(),
    );
  });
  registerObjectCommand('isCursorActive', (object) =>
    [object['_currentTickState'], object['_currentTickCompleteState']].some(
      (cursorAnimation) => cursorAnimation && !cursorAnimation.isDone(),
    ),
  );

  globalThis.__e2e = {
    setup: async () => {
      await Promise.all(setupTasks);
      return 'null';
    },
    teardown: async () => {
      await Promise.all(teardownTasks.map((cb) => cb()));
      return 'null';
    },
    call: async (name, json) => {
      const handler = commands.get(name);
      if (!handler) throw new Error(`Unknown e2e command "${name}"`);
      const result = await handler(JSON.parse(json));
      return JSON.stringify(result === undefined ? null : result);
    },
    commands: () => [...commands.keys()],
  };
})();
