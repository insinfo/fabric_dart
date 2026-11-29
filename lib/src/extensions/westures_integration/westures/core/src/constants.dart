// Port of westures 1.1.1 core/src/constants.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

/// List of events that trigger the cancel phase.
const List<String> CANCEL_EVENTS = [
  'blur',
  'pointercancel',
  'touchcancel',
  'mouseleave',
];

/// List of keyboard events that trigger a restart.
const List<String> KEYBOARD_EVENTS = [
  'keydown',
  'keyup',
];

/// List of mouse events to listen to.
const List<String> MOUSE_EVENTS = [
  'mousedown',
  'mousemove',
  'mouseup',
];

/// List of pointer events to listen to.
const List<String> POINTER_EVENTS = [
  'pointerdown',
  'pointermove',
  'pointerup',
];

/// List of touch events to listen to.
const List<String> TOUCH_EVENTS = [
  'touchend',
  'touchmove',
  'touchstart',
];

/// List of potentially state-modifying keys.
/// Entries are: ['altKey', 'ctrlKey', 'metaKey', 'shiftKey'].
const List<String> STATE_KEYS = [
  'altKey',
  'ctrlKey',
  'metaKey',
  'shiftKey',
];

/// List of the 'key' values on KeyboardEvent objects of the potentially
/// state-modifying keys.
const List<String> STATE_KEY_STRINGS = [
  'Alt',
  'Control',
  'Meta',
  'Shift',
];

/// The cancel phase.
const String CANCEL = 'cancel';

/// The end phase.
const String END = 'end';

/// The move phase.
const String MOVE = 'move';

/// The start phase.
const String START = 'start';

/// The recognized phases.
const List<String> PHASES = [START, MOVE, END, CANCEL];

/// Object that normalizes the names of window events to be either of type start,
/// move, end, or cancel.
///
/// PORT NOTE: JS `PHASE[event.type]` is `undefined` for other event types
/// (e.g. `mouseleave`); the Dart map lookup returns `null` likewise.
const Map<String, String> PHASE = {
  'blur': CANCEL,
  'pointercancel': CANCEL,
  'touchcancel': CANCEL,
  'mouseup': END,
  'pointerup': END,
  'touchend': END,
  'mousemove': MOVE,
  'pointermove': MOVE,
  'touchmove': MOVE,
  'mousedown': START,
  'pointerdown': START,
  'touchstart': START,
};
