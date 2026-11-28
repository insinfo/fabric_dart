// Port of fabric.js `src/util/internals/uid.ts`.

int _id = 0;

int uid() => _id++;
