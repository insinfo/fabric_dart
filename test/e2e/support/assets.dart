// Port of the asset globals installed by fabric.js e2e `fixtures/base.ts` and
// `setup/setupApp.ts` (`getAssetName`, `getAsset`, `getFixtureName`,
// `getImage`) for tests running inside the browser (`dart test -p chrome`).
@TestOn('browser')
library;

import 'dart:async';
import 'dart:js_interop';

import 'package:test/test.dart';
import 'package:web/web.dart' as web;

import '../../support/golden.dart' show packageRootUri;

/// TS `getAssetName`: url of `test/visual/assets/<name>`.
String getAssetName(String name) =>
    packageRootUri().resolve('test/visual/assets/$name').toString();

/// TS `getFixtureName`: url of `test/fixtures/<name>`.
String getFixtureName(String name) =>
    packageRootUri().resolve('test/fixtures/$name').toString();

/// TS `getAsset`: text content of an asset.
Future<String> getAsset(String name) async {
  final res = await web.window.fetch(getAssetName(name).toJS).toDart;
  if (!res.ok) throw StateError('Cannot fetch asset $name (${res.status})');
  return (await res.text().toDart).toDart;
}

/// TS `getImage`: loads a fixture image element.
Future<web.HTMLImageElement> getImage(String filename) {
  final completer = Completer<web.HTMLImageElement>();
  final img = web.document.createElement('img') as web.HTMLImageElement;
  img.onload = ((web.Event _) {
    img.onload = null;
    img.onerror = null;
    completer.complete(img);
  }).toJS;
  img.onerror = ((web.Event e) {
    img.onload = null;
    img.onerror = null;
    completer.completeError(StateError('Cannot load image $filename'));
  }).toJS;
  img.src = getFixtureName(filename);
  return completer.future;
}
