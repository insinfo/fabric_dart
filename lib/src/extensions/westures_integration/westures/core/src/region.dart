// Port of westures 1.1.1 core/src/Region.js (MIT, Michael van der Kamp).
// See ../../LICENSE.
//
// PORT NOTE: the bound listeners (JS `this.arbitrate.bind(this)` etc.) are
// kept as `JSFunction` fields. westures 1.1.1 never removes them (there is no
// `deactivate`), and neither does this port.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'constants.dart';
import 'gesture.dart';
import 'state.dart';
import 'utils.dart';

/// Allows the user to specify the control region which will listen for user
/// input events.
///
/// @param {Element} [element=null] - The element which should listen to input
/// events. If not provided, will be set to the window unless operating in
/// "headless" mode.
/// @param {object} [options]
/// @param {boolean} [options.capture=false] - Whether the region uses the
/// capture phase of input events. If false, uses the bubbling phase.
/// @param {boolean} [options.preferPointer=true] - If false, the region listens
/// to mouse/touch events instead of pointer events.
/// @param {boolean} [options.preventDefault=true] - Whether the default
/// browser functionality should be disabled. This option should most likely be
/// ignored. Here there by dragons if set to false.
/// @param {string} [options.touchAction='none'] - Value to set the CSS
/// 'touch-action' property to on elements added to the region.
/// @param {boolean} [options.headless=false] - Set to true to turn on "headless"
/// mode. This mode is intended for use outside of a browser environment. It does
/// not listen to window events, so instead you will have to send events directly
/// into the region. Pointer down/move/up events should be sent to
/// Region.arbitrate(event), cancel events should be sent to
/// Region.cancel(event), and keyboard events should be sent to
/// Region.handleKeyboardEvent(event). You do not need to supply an element to
/// the Region constructor in this mode, but you will still need to attach
/// elements to Gestures, and the events you pass in should specify event.target
/// appropriately, in order to select which gestures to run.
class Region {
  factory Region([web.EventTarget? element, Map<String, dynamic>? options]) {
    final opts = <String, dynamic>{...Region.DEFAULTS, ...?options};
    if (element == null) {
      if (opts['headless'] == true) {
        element = null;
      } else {
        element = web.window;
      }
    }
    final region = Region._(element, opts);
    if (opts['headless'] != true) {
      // Begin operating immediately.
      region.activate();
    }
    return region;
  }

  Region._(this.element, this.options)
      : state = State(element, options['headless'] == true);

  static Map<String, dynamic> DEFAULTS = {
    'capture': false,
    'preferPointer': true,
    'preventDefault': true,
    'touchAction': 'none',
    'headless': false,
  };

  /// The list of relations between elements, their gestures, and the handlers.
  Set<Gesture> gestures = <Gesture>{};

  /// The list of active gestures for the current input session.
  Set<Gesture> activeGestures = <Gesture>{};

  /// The base list of potentially active gestures for the current input
  /// session.
  Set<Gesture> potentialGestures = <Gesture>{};

  /// The element being bound to.
  web.EventTarget? element;

  /// The user-supplied options for the Region.
  Map<String, dynamic> options;

  /// The internal state object for a Region.  Keeps track of inputs.
  State state;

  late final JSFunction _arbitrateJs = ((web.Event e) => arbitrate(e)).toJS;
  late final JSFunction _cancelJs = ((web.Event e) => cancel(e)).toJS;
  late final JSFunction _handleKeyboardEventJs =
      ((web.Event e) => handleKeyboardEvent(e as web.KeyboardEvent)).toJS;

  /// Activates the region by adding event listeners for all appropriate input
  /// events to the region's element.
  ///
  /// @private
  void activate() {
    /*
     * Listening to both mouse and touch comes with the difficulty that
     * preventDefault() must be called to prevent both events from iterating
     * through the system. However I have left it as an option to the end user,
     * which defaults to calling preventDefault(), in case there's a use-case I
     * haven't considered or am not aware of.
     *
     * It also may be a good idea to keep regions small in large pages.
     *
     * See:
     *  https://www.html5rocks.com/en/mobile/touchandmouse/
     *  https://developer.mozilla.org/en-US/docs/Web/API/Touch_events
     *  https://developer.mozilla.org/en-US/docs/Web/API/Pointer_events
     */
    List<String> eventNames = [];
    if (options['preferPointer'] == true &&
        (web.window as JSObject).getProperty<JSAny?>('PointerEvent'.toJS) !=
            null) {
      eventNames = POINTER_EVENTS;
    } else {
      eventNames = [...MOUSE_EVENTS, ...TOUCH_EVENTS];
    }

    // Bind detected browser events to the region element.
    for (final eventName in eventNames) {
      element!.addEventListener(
        eventName,
        _arbitrateJs,
        web.AddEventListenerOptions(
          capture: options['capture'] == true,
          once: false,
          passive: false,
        ),
      );
    }

    for (final eventName in CANCEL_EVENTS) {
      web.window.addEventListener(eventName, _cancelJs);
    }

    for (final eventName in KEYBOARD_EVENTS) {
      web.window.addEventListener(eventName, _handleKeyboardEventJs);
    }
  }

  /// Handles a cancel event. Resets the state and the active / potential gesture
  /// lists.
  ///
  /// @private
  /// @param {Event} event - The event emitted from the window object.
  void cancel(web.Event event) {
    if (options['preventDefault'] == true) {
      event.preventDefault();
    }
    for (final input in state.inputs) {
      input.update(event);
    }
    for (final gesture in activeGestures) {
      gesture.evaluateHook(CANCEL, state);
    }
    state = State(element, options['headless'] == true);
    resetActiveGestures();
  }

  /// Handles a keyboard event, triggering a restart of any gestures that need
  /// it.
  ///
  /// @private
  /// @param {KeyboardEvent} event - The keyboard event.
  void handleKeyboardEvent(web.KeyboardEvent event) {
    if (STATE_KEY_STRINGS.contains(event.key)) {
      state.event = event;
      final oldActiveGestures = activeGestures;
      setActiveGestures();

      for (final gesture in setDifference(oldActiveGestures, activeGestures)) {
        gesture.evaluateHook(END, state);
      }
      for (final gesture in setDifference(activeGestures, oldActiveGestures)) {
        gesture.evaluateHook(START, state);
      }
    }
  }

  /// Resets the active gestures.
  ///
  /// @private
  void resetActiveGestures() {
    potentialGestures = <Gesture>{};
    activeGestures = <Gesture>{};
  }

  /// Selects active gestures from the list of potentially active gestures.
  ///
  /// @private
  void setActiveGestures() {
    activeGestures = setFilter(potentialGestures, (gesture) {
      return gesture.isEnabled(state);
    });
  }

  /// Selects the potentially active gestures.
  ///
  /// @private
  void setPotentialGestures() {
    final input = state.inputs[0];
    potentialGestures = setFilter(gestures, (gesture) {
      return input.initialElements.has(gesture.element);
    });
  }

  /// Selects the gestures that are active for the current input sequence.
  ///
  /// @private
  /// @param {Event} event - The event emitted from the window object.
  /// @param {boolean} isInitial - Whether this is an initial contact.
  void updateActiveGestures(web.Event event, bool isInitial) {
    if (PHASE[event.type] == START) {
      if (isInitial) {
        setPotentialGestures();
      }
      setActiveGestures();
    }
  }

  /// Evaluates whether the current input session has completed.
  ///
  /// @private
  /// @param {Event} event - The event emitted from the window object.
  void pruneActiveGestures(web.Event event) {
    if (PHASE[event.type] == END) {
      if (state.hasNoInputs()) {
        resetActiveGestures();
      } else {
        setActiveGestures();
      }
    }
  }

  /// All input events flow through this function. It makes sure that the input
  /// state is maintained, determines which gestures to analyze based on the
  /// initial position of the inputs, calls the relevant gesture hooks, and
  /// dispatches gesture data.
  ///
  /// @private
  /// @param {Event} event - The event emitted from the window object.
  void arbitrate(web.Event event) {
    final isInitial = state.hasNoInputs();
    state.updateAllInputs(event);
    updateActiveGestures(event, isInitial);

    if (activeGestures.isNotEmpty) {
      if (options['preventDefault'] == true) event.preventDefault();

      // JS `Set.forEach` visits the set as it is mutated; the hooks never
      // mutate it, so iterating over a copy is equivalent and safe in Dart.
      for (final gesture in activeGestures.toList()) {
        // PHASE[event.type] is always a phase here: only the listened
        // pointer/mouse/touch events reach arbitrate.
        gesture.evaluateHook(PHASE[event.type]!, state);
      }
    }

    state.clearEndedInputs();
    pruneActiveGestures(event);
  }

  /// Adds the given gesture to the region.
  ///
  /// @param {westures-core.Gesture} gesture - Instantiated gesture to add.
  void addGesture(Gesture gesture) {
    if (options['headless'] != true) {
      gesture.element.style.touchAction = options['touchAction'] as String;
    }
    gestures.add(gesture);
  }

  /// Removes the given gesture from the region.
  ///
  /// @param {westures-core.Gesture} gesture - Instantiated gesture to add.
  void removeGesture(Gesture gesture) {
    gestures.remove(gesture);
    potentialGestures.remove(gesture);
    activeGestures.remove(gesture);
  }

  /// Retrieves Gestures by their associated element.
  ///
  /// @param {Element} element - The element for which to find gestures.
  ///
  /// @return {westures-core.Gesture[]} Gestures to which the element is bound.
  Set<Gesture> getGesturesByElement(web.EventTarget element) {
    return setFilter(
        gestures, (gesture) => sameJsObject(gesture.element, element));
  }

  /// Remove all gestures bound to the given element.
  ///
  /// @param {Element} element - The element to unbind.
  void removeGesturesByElement(web.EventTarget element) {
    getGesturesByElement(element).forEach(removeGesture);
  }
}
