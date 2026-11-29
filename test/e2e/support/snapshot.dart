// VM side: Playwright `expect(buffer).toMatchSnapshot({ name,
// maxDiffPixelRatio })` for PNG screenshots.
//
// * Golden: `test/e2e/<app id>/snapshots/<name>` (upstream PNGs), overridden
//   by `test/e2e/<app id>/snapshots_local/<name>` when present (platform
//   differences proven with the upstream JS oracle, see doc/E2E_PLAN.md).
// * Comparison: `pixelmatch` threshold 0.2, fails when
//   `diffPixels / totalPixels > maxDiffPixelRatio` (default 0.02, from
//   playwright.config.ts).
// * On failure the actual, expected and diff PNGs are written to
//   `.dart_tool/e2e/failures/<app id>/` (path printed in the failure).
//   `E2E_SAVE_ALL=1` writes them for passing comparisons too and
//   `E2E_VERBOSE=1` prints every comparison ratio.
@TestOn('vm')
library;

import 'dart:io';
import 'dart:typed_data';

import 'package:image/image.dart' as img;
import 'package:test/test.dart';

import '../../support/pixelmatch.dart';
import 'build.dart';

/// Decoded RGBA image.
class RgbaImage {
  RgbaImage(this.width, this.height, this.data);
  final int width;
  final int height;
  final Uint8List data;

  factory RgbaImage.decode(List<int> png) {
    final decoded = img.decodePng(Uint8List.fromList(png));
    if (decoded == null) throw StateError('Invalid PNG');
    final rgba = decoded.convert(numChannels: 4, format: img.Format.uint8);
    return RgbaImage(rgba.width, rgba.height,
        Uint8List.fromList(rgba.getBytes(order: img.ChannelOrder.rgba)));
  }

  List<int> encode() => img.encodePng(img.Image.fromBytes(
      width: width,
      height: height,
      bytes: data.buffer,
      numChannels: 4,
      order: img.ChannelOrder.rgba));
}

/// Path (relative to the package root) of the golden [name] of [appId].
String goldenPath(String appId, String name) {
  final local = 'test/e2e/$appId/snapshots_local/$name';
  if (File('${packageRoot()}/$local').existsSync()) return local;
  return 'test/e2e/$appId/snapshots/$name';
}

/// Compares [png] with the golden [name] of [appId].
SnapshotComparison compareWithSnapshot(
    List<int> png, String appId, String name) {
  final golden = File('${packageRoot()}/${goldenPath(appId, name)}');
  final actual = RgbaImage.decode(png);
  final expected = RgbaImage.decode(golden.readAsBytesSync());
  return compareRgba(actual.data, actual.width, actual.height, expected.data,
      expected.width, expected.height);
}

/// TS `expect(png, message).toMatchSnapshot({ name, maxDiffPixelRatio })`.
void expectMatchesSnapshotOf(String appId, List<int> png, String name,
    {double maxDiffPixelRatio = 0.02, String? reason, String? artifactsDir}) {
  final goldenRel = goldenPath(appId, name);
  final golden = File('${packageRoot()}/$goldenRel');
  final failDir = '${e2eOutDir()}/failures/${artifactsDir ?? appId}';
  final base = name.replaceAll(RegExp(r'\.png$'), '');
  if (!golden.existsSync()) {
    Directory(failDir).createSync(recursive: true);
    File('$failDir/$base-actual.png').writeAsBytesSync(png);
    fail('${reason != null ? '$reason: ' : ''}snapshot "$goldenRel" does '
        'not exist; actual written to $failDir/$base-actual.png');
  }
  final result = compareWithSnapshot(png, appId, name);
  if (Platform.environment['E2E_VERBOSE'] == '1') {
    print('[snapshot] $goldenRel: $result (allowed $maxDiffPixelRatio)');
  }
  if (result.passes(maxDiffPixelRatio) &&
      Platform.environment['E2E_SAVE_ALL'] != '1') {
    return;
  }
  Directory(failDir).createSync(recursive: true);
  File('$failDir/$base-actual.png').writeAsBytesSync(png);
  File('$failDir/$base-expected.png')
      .writeAsBytesSync(golden.readAsBytesSync());
  if (result.sizeMismatch == null) {
    final actual = RgbaImage.decode(png);
    final expected = RgbaImage.decode(golden.readAsBytesSync());
    final diff = Uint8List(actual.data.length);
    pixelmatch(Uint8List.fromList(actual.data),
        Uint8List.fromList(expected.data), actual.width, actual.height,
        output: diff, threshold: 0.2);
    File('$failDir/$base-diff.png').writeAsBytesSync(
        RgbaImage(actual.width, actual.height, diff).encode());
  }
  if (result.passes(maxDiffPixelRatio)) return;
  fail('${reason != null ? '$reason: ' : ''}snapshot "$goldenRel" does not '
      'match: $result, allowed ratio $maxDiffPixelRatio '
      '(actual/expected/diff in $failDir)');
}

/// TS `expect(a).toEqual(b)` / `.not.toEqual(b)` on screenshot buffers,
/// without dumping the bytes on failure.
void expectSameBytes(List<int> actual, List<int> expected,
    {bool equal = true, String? reason}) {
  var same = actual.length == expected.length;
  for (var i = 0; same && i < actual.length; i++) {
    if (actual[i] != expected[i]) same = false;
  }
  if (same != equal) {
    fail('${reason != null ? '$reason: ' : ''}expected the buffers '
        '${equal ? '' : 'not '}to be equal '
        '(${actual.length} vs ${expected.length} bytes)');
  }
}
