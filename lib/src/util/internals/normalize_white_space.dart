// Port of fabric.js `src/util/internals/normalizeWhiteSpace.ts`.

final RegExp _reWs = RegExp(r'\s+');

String normalizeWs(String value) => value.replaceAll(_reWs, ' ');
