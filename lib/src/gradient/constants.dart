// Port of fabric.js `src/gradient/constants.ts`.

const Map<String, double> linearDefaultCoords = {
  'x1': 0,
  'y1': 0,
  'x2': 0,
  'y2': 0,
};

const Map<String, double> radialDefaultCoords = {
  ...linearDefaultCoords,
  'r1': 0,
  'r2': 0,
};
