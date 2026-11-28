// Port of fabric.js `src/util/typeAssertions.spec.ts`.
@TestOn('browser')
library;

import 'package:fabric_dart/src/canvas/canvas.dart';
import 'package:fabric_dart/src/gradient/gradient.dart';
import 'package:fabric_dart/src/pattern/pattern.dart';
import 'package:fabric_dart/src/shadow.dart';
import 'package:fabric_dart/src/shapes/active_selection.dart';
import 'package:fabric_dart/src/shapes/group.dart';
import 'package:fabric_dart/src/shapes/i_text/i_text.dart';
import 'package:fabric_dart/src/shapes/path.dart';
import 'package:fabric_dart/src/shapes/text/text.dart';
import 'package:fabric_dart/src/shapes/textbox.dart';
import 'package:fabric_dart/src/util/type_assertions.dart';
import 'package:test/test.dart';
import 'package:web/web.dart' as web;

class NewText extends Textbox {
  NewText(super.text, [super.options]);
  String status = 'new';
  static const String classType = 'NewText';
  @override
  String get constructorType => classType;
}

class NewPath extends Path {
  NewPath(super.path, [super.options]);
  String status = 'new';
  static const String classType = 'NewPath';
  @override
  String get constructorType => classType;
}

web.HTMLImageElement _image() => web.HTMLImageElement()
  ..width = 100
  ..height = 100;

void main() {
  group('typeAssertions', () {
    group('isTextObject', () {
      test('can detect FabricText', () {
        final text = FabricText('hello');
        expect(isTextObject(text), true);
      });
      test('can detect IText', () {
        final text = IText('hello');
        expect(isTextObject(text), true);
      });
      test('can detect Textbox', () {
        final text = Textbox('hello');
        expect(isTextObject(text), true);
      });
      test('can detect other subclasses', () {
        final newText = NewText('hello world');
        expect(isTextObject(newText), true);
      });
      test('can safeguard against other FabricObjects', () {
        final path = Path('M 0 0 L 1 1');
        expect(isTextObject(path), false);
      });
    });
    group('isPath', () {
      test('can detect Path', () {
        final path = Path('M 0 0 L 1 1');
        expect(isPath(path), true);
      });
      test('can detect other subclasses', () {
        final newPath = NewPath('M 0 0 L 1 1');
        expect(isPath(newPath), true);
      });
      test('can guard against other FabricObjects', () {
        final text = Textbox('hello');
        expect(isPath(text), false);
      });
    });
    group('isPattern', () {
      test('can detect Pattern', () {
        final pattern = Pattern({'source': _image()});
        expect(isPattern(pattern), true);
      });
      test('can guard against Gradient', () {
        final gradient = Gradient({'type': 'linear'});
        expect(isPattern(gradient), false);
      });
      test('can guard against Shadow', () {
        final shadow = Shadow({'offsetX': 10});
        expect(isPattern(shadow), false);
      });
    });
    group('isFiller', () {
      test('can detect Pattern', () {
        final pattern = Pattern({'source': _image()});
        expect(isFiller(pattern), true);
      });
      test('can detect Gradient', () {
        final gradient = Gradient({'type': 'linear'});
        expect(isFiller(gradient), true);
      });
      test('can guard against string', () {
        const filler = 'red';
        expect(isFiller(filler), false);
      });
      test('can guard against null', () {
        const Object? filler = null;
        expect(isFiller(filler), false);
      });
    });
    group('isSerializableFiller', () {
      test('can detect Pattern', () {
        final pattern = Pattern({'source': _image()});
        expect(isSerializableFiller(pattern), true);
      });
      test('can detect Gradient', () {
        final gradient = Gradient({'type': 'linear'});
        expect(isSerializableFiller(gradient), true);
      });
    });
    group('isActiveSelection', () {
      test('can detect activeSelection', () {
        final as = ActiveSelection([], {'canvas': Canvas()});
        expect(isActiveSelection(as), true);
      });
      test('can safeguard against a group', () {
        final group = Group([]);
        expect(isActiveSelection(group), false);
      });
    });
  });
}
