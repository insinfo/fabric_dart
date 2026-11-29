// VM side of the e2e interaction harness: static server (equivalent of the
// vite dev server of packages/e2e).
//
// * `/e2e_app/*`   → `.dart_tool/e2e/*` (compiled browser app)
// * everything else → the package root (`/test/e2e/app/index.html`,
//   `/test/visual/assets/*`, `/test/fixtures/*`, `/referencies/...`).
@TestOn('vm')
library;

import 'dart:io';

import 'package:shelf/shelf.dart';
import 'package:shelf/shelf_io.dart' as shelf_io;
import 'package:shelf_static/shelf_static.dart';
import 'package:test/test.dart';

import 'build.dart';

/// Starts the server on `127.0.0.1` with a free port.
Future<HttpServer> startE2EServer() {
  final app = createStaticHandler(e2eOutDir());
  final files = createStaticHandler(packageRoot());
  Response notCached(Response r) =>
      r.change(headers: {'cache-control': 'no-store'});
  Future<Response> handler(Request request) async {
    final path = request.url.path;
    if (path.startsWith('e2e_app/')) {
      return notCached(await app(request.change(path: 'e2e_app')));
    }
    return notCached(await files(request));
  }

  return shelf_io.serve(handler, InternetAddress.loopbackIPv4, 0);
}
