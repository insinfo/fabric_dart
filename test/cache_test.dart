// Port of fabric.js `src/cache.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/cache.dart';
import 'package:fabric_dart/src/config.dart';
import 'package:test/test.dart';

void main() {
  group('cache', () {
    group('clearFontCache', () {
      test('removes specified font cache or all caches', () {
        expect(cache.clearFontCache, isA<Function>());

        cache.charWidthsCache['arial'] = {
          'some': {'aa': 10}
        };
        cache.charWidthsCache['helvetica'] = {
          'some': {'aa': 11}
        };
        cache.clearFontCache('arial');
        expect(cache.charWidthsCache['arial'], isNull);
        expect(cache.charWidthsCache['helvetica']?['some'], isA<Map>());

        cache.clearFontCache();
        expect(cache.charWidthsCache.length, 0);
      });

      test('handles case-insensitive font names', () {
        cache.charWidthsCache['arial'] = {
          'some': {'aa': 10}
        };
        cache.charWidthsCache['helvetica'] = {
          'some': {'aa': 11}
        };
        cache.clearFontCache('ARIAL');
        expect(cache.charWidthsCache['arial'], isNull);
        expect(cache.charWidthsCache['helvetica']?['some'], isA<Map>());
      });
    });

    group('limitDimsByArea', () {
      final perfLimit = config.perfLimitSizeTotal;

      setUp(() {
        config.perfLimitSizeTotal = 10000;
      });

      tearDown(() {
        config.perfLimitSizeTotal = perfLimit;
      });

      test('limitDimsByArea provides correct dimensions for aspect ratio 1',
          () {
        expect(cache.limitDimsByArea, isA<Function>());
        final [x, y] = cache.limitDimsByArea(1);
        expect(x, 100);
        expect(y, 100);
      });

      test('limitDimsByArea provides correct dimensions for aspect ratio > 1',
          () {
        final [x, y] = cache.limitDimsByArea(3);
        expect(x, 173);
        expect(y, 57);
      });

      test('limitDimsByArea provides correct dimensions for aspect ratio < 1',
          () {
        final [x, y] = cache.limitDimsByArea(1 / 3);
        expect(x, 57);
        expect(y, 173);
      });
    });
  });
}
