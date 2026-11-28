// Port of fabric.js `src/util/typeAssertions.ts`.
//
// PORT NOTE: TS uses duck typing (`filler.toLive !== undefined`,
// `typeof obj._renderText === 'function'`, ...). Dart uses `is` checks on the
// corresponding classes.

import '../gradient/gradient.dart';
import '../pattern/pattern.dart';
import '../shapes/active_selection.dart';
import '../shapes/path.dart';
import '../shapes/text/text.dart';

/// TS: `filler is TFiller` (Gradient or Pattern).
bool isFiller(Object? filler) => filler is Gradient || filler is Pattern;

/// TS: `filler is TFiller` with a `toObject` method (Gradient or Pattern).
bool isSerializableFiller(Object? filler) =>
    filler is Gradient || filler is Pattern;

bool isPattern(Object? filler) => filler is Pattern;

bool isTextObject(Object? fabricObject) => fabricObject is FabricText;

/// we could use instanceof but that would mean pulling in Text code for a simple check
/// @todo discuss what to do and how to do
bool isPath(Object? fabricObject) => fabricObject is Path;

bool isActiveSelection(Object? fabricObject) =>
    fabricObject is ActiveSelection;
