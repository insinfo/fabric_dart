// Port of westures 1.1.1 core/src/State.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

import 'dart:js_interop';
import 'dart:js_interop_unsafe';

import 'package:web/web.dart' as web;

import 'constants.dart';
import 'input.dart';
import 'point_2d.dart';

/// Keeps track of currently active and ending input points on the interactive
/// surface.
///
/// @param {Element} element - The element underpinning the associated Region.
/// @param {boolean} [headless=false] - Whether westures is operating in
/// "headless" mode.
class State {
  State(this.element, [this.headless = false]);

  /// Keep a reference to the element for the associated region.
  ///
  /// PORT NOTE: the region element may be the `window` (Region default), so
  /// the type is [web.EventTarget].
  web.EventTarget? element;

  /// Whether westures is operating in "headless" mode.
  bool headless;

  /// Keeps track of the current Input objects.
  ///
  /// PORT NOTE: JS `this[Symbol.for('inputs')]` (a `Map`, insertion ordered
  /// like the Dart default `LinkedHashMap`).
  final Map<int, Input> _inputs = <int, Input>{};

  /// All currently valid inputs, including those that have ended.
  List<Input> inputs = [];

  /// The array of currently active inputs, sourced from the current Input
  /// objects. "Active" is defined as not being in the 'end' phase.
  List<Input> active = [];

  /// The array of latest point data for the currently active inputs, sourced
  /// from this.active.
  List<Point2D> activePoints = [];

  /// The centroid of the currently active points.
  ///
  /// PORT NOTE: JS starts with `{}` (an empty object) and becomes `null` when
  /// there are no active points; Dart uses `null` for both.
  Point2D? centroid;

  /// The latest event that the state processed.
  web.Event? event;

  /// Deletes all inputs that are in the 'end' phase.
  void clearEndedInputs() {
    _inputs.removeWhere((k, v) => v.phase == 'end');
  }

  /// @param {string} phase - One of 'start', 'move', 'end', or 'cancel'.
  ///
  /// @return {westures-core.Input[]} Inputs in the given phase.
  List<Input> getInputsInPhase(String phase) {
    return inputs.where((i) => i.phase == phase).toList();
  }

  /// @param {string} phase - One of 'start', 'move', 'end', or 'cancel'.
  ///
  /// @return {westures-core.Input[]} Inputs <b>not</b> in the given phase.
  List<Input> getInputsNotInPhase(String phase) {
    return inputs.where((i) => i.phase != phase).toList();
  }

  /// @return {boolean} True if there are no active inputs. False otherwise.
  bool hasNoInputs() {
    return _inputs.isEmpty;
  }

  /// Update the input with the given identifier using the given event.
  ///
  /// @private
  ///
  /// @param {Event} event - The event being captured.
  /// @param {number} identifier - The identifier of the input to update.
  void updateInput(web.Event event, int identifier) {
    switch (PHASE[event.type]) {
      case START:
        _inputs[identifier] = Input(event, identifier, headless);
        if (!headless) {
          try {
            _callOnElement('setPointerCapture', identifier);
          } catch (e) {
            // NOP: Optional operation failed.
          }
        }
        break;

      // All of 'end', 'move', and 'cancel' perform updates, hence the
      // following fall-throughs
      case END:
        if (!headless) {
          try {
            _callOnElement('releasePointerCapture', identifier);
          } catch (e) {
            // NOP: Optional operation failed.
          }
        }
        _updateExisting(event, identifier);
        break;
      case CANCEL:
      case MOVE:
        _updateExisting(event, identifier);
        break;

      default:
        web.console.warn('Unrecognized event type: ${event.type}'.toJS);
    }
  }

  void _updateExisting(web.Event event, int identifier) {
    if (_inputs.containsKey(identifier)) {
      _inputs[identifier]!.update(event);
    }
  }

  /// JS `this.element.setPointerCapture(identifier)`: throws (and is caught
  /// by the caller) when the element has no such method (e.g. `window`), or
  /// when the pointer id is not active, exactly like the JS call.
  void _callOnElement(String method, int identifier) {
    final el = element as JSObject?;
    if (el == null) {
      throw StateError('Cannot read properties of null');
    }
    el.callMethod<JSAny?>(method.toJS, identifier.toJS);
  }

  /// Updates the inputs with new information based upon a new event being fired.
  ///
  /// @private
  /// @param {Event} event - The event being captured.
  void updateAllInputs(web.Event event) {
    if (POINTER_EVENTS.contains(event.type)) {
      updateInput(event, (event as web.PointerEvent).pointerId);
    } else if (MOUSE_EVENTS.contains(event.type)) {
      if ((event as web.MouseEvent).button == 0) {
        updateInput(event, event.button);
      }
    } else if (TOUCH_EVENTS.contains(event.type)) {
      final changedTouches = (event as web.TouchEvent).changedTouches;
      for (var i = 0; i < changedTouches.length; i++) {
        updateInput(event, changedTouches.item(i)!.identifier);
      }
    } else {
      throw StateError('Unexpected event type: ${event.type}');
    }
    updateFields(event);
  }

  /// Updates the convenience fields.
  ///
  /// @private
  /// @param {Event} event - Event with which to update the convenience fields.
  void updateFields(web.Event event) {
    inputs = _inputs.values.toList();
    active = getInputsNotInPhase('end');
    activePoints = active.map((i) => i.current.point).toList();
    centroid = Point2D.centroid(activePoints);
    this.event = event;
  }
}
