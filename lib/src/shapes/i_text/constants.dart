// Port of fabric.js `src/shapes/IText/constants.ts`.
// ignore_for_file: constant_identifier_names

/// TS: `Record<KeyboardEvent['keyCode'], CursorHandlingMethods | (string & {})>`
///
/// Maps a `keyCode` to the NAME of an instance method. The name is resolved at
/// runtime by `ITextKeyBehavior.callKeyMapMethod` (Dart has no `this[name]`).
typedef TKeyMapIText = Map<int, String>;

/// `'moveCursorUp' | 'moveCursorDown' | 'moveCursorLeft' | 'moveCursorRight'
/// | 'exitEditing' | 'copy' | 'cut' | 'cmdAll'`
typedef CursorHandlingMethods = String;

const CursorHandlingMethods _MOVE_CURSOR_UP = 'moveCursorUp';
const CursorHandlingMethods _MOVE_CURSOR_DOWN = 'moveCursorDown';
const CursorHandlingMethods _MOVE_CURSOR_LEFT = 'moveCursorLeft';
const CursorHandlingMethods _MOVE_CURSOR_RIGHT = 'moveCursorRight';
const CursorHandlingMethods _EXIT_EDITING = 'exitEditing';

// @TODO look into import { Key } from 'ts-key-enum';
// and transition from keyCode to Key
// also reduce string duplication
TKeyMapIText keysMap = <int, String>{
  9: _EXIT_EDITING,
  27: _EXIT_EDITING,
  33: _MOVE_CURSOR_UP,
  34: _MOVE_CURSOR_DOWN,
  35: _MOVE_CURSOR_RIGHT,
  36: _MOVE_CURSOR_LEFT,
  37: _MOVE_CURSOR_LEFT,
  38: _MOVE_CURSOR_UP,
  39: _MOVE_CURSOR_RIGHT,
  40: _MOVE_CURSOR_DOWN,
};

TKeyMapIText keysMapRtl = <int, String>{
  9: _EXIT_EDITING,
  27: _EXIT_EDITING,
  33: _MOVE_CURSOR_UP,
  34: _MOVE_CURSOR_DOWN,
  35: _MOVE_CURSOR_LEFT,
  36: _MOVE_CURSOR_RIGHT,
  37: _MOVE_CURSOR_RIGHT,
  38: _MOVE_CURSOR_UP,
  39: _MOVE_CURSOR_LEFT,
  40: _MOVE_CURSOR_DOWN,
};

/// For functionalities on keyUp + ctrl || cmd
TKeyMapIText ctrlKeysMapUp = <int, String>{
  67: 'copy',
  // there was a reason this wasn't deleted. for now leave it here
  88: 'cut',
};

/// For functionalities on keyDown + ctrl || cmd
TKeyMapIText ctrlKeysMapDown = <int, String>{
  65: 'cmdAll',
};
