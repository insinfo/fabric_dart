// Port of westures 1.1.1 core/src/Input.js (MIT, Michael van der Kamp).
// See ../../LICENSE.

import 'package:web/web.dart' as web;

import 'pointer_data.dart';
import 'utils.dart';

/// PORT NOTE: JS `WeakSet.<Element>` of the elements along the propagation
/// path. Dart has no `WeakSet` for JS objects, so this keeps the (short)
/// list for the lifetime of the input and [has] compares with JS `===`.
class InitialElements {
  InitialElements(this.elements);

  /// The elements along the original event's propagation path.
  final List<web.EventTarget> elements;

  /// JS `WeakSet.prototype.has`.
  bool has(web.EventTarget? element) =>
      elements.any((e) => sameJsObject(e, element));
}

/// Tracks a single input and contains information about the current, previous,
/// and initial events.
///
/// @param {(PointerEvent | MouseEvent | TouchEvent)} event - The input event
/// which will initialize this Input object.
/// @param {number} identifier - The identifier for this input, so that it can
/// be located in subsequent Event objects.
class Input {
  factory Input(web.Event event, int identifier, [bool headless = false]) {
    final currentData = PointerData(event, identifier);

    final InitialElements initialElements;
    if (headless) {
      initialElements = InitialElements([
        if (event.target != null) event.target!,
      ]);
    } else {
      initialElements = InitialElements(getPropagationPath(event));
    }
    return Input._(initialElements, currentData, identifier);
  }

  Input._(this.initialElements, PointerData currentData, this.identifier)
      : initial = currentData,
        current = currentData,
        previous = currentData;

  /// The set of elements along the original event's propagation path at the
  /// time it was dispatched.
  InitialElements initialElements;

  /// Holds the initial data from the mousedown / touchstart / pointerdown that
  /// began this input.
  PointerData initial;

  /// Holds the most current pointer data for this Input.
  PointerData current;

  /// Holds the previous pointer data for this Input.
  PointerData previous;

  /// The identifier for the pointer / touch / mouse button associated with
  /// this input.
  int identifier;

  /// The phase of the input: 'start' or 'move' or 'end' or 'cancel'
  String? get phase => current.type;

  /// The timestamp of the initiating event for this input.
  int get startTime => initial.time;

  /// The amount of time elapsed between the start of this input and its latest
  /// event.
  int get elapsedTime => current.time - initial.time;

  /// @return {number} The distance between the initiating event for this input
  ///    and its current event.
  double totalDistance() {
    return initial.point.distanceTo(current.point);
  }

  /// Saves the given raw event in PointerData form as the current data for this
  /// input, pushing the old current data into the previous slot, and tossing
  /// out the old previous data.
  void update(web.Event event) {
    previous = current;
    current = PointerData(event, identifier);
  }
}
