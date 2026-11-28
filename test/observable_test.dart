// Port of fabric.js `src/Observable.spec.ts`.
//
// PORT NOTE: Dart has no overloads, so the object syntax of `on`/`once`/`off`
// maps to `onMany`/`onceMany`/`offMany`. Handlers receive a [FabricEvent]
// that wraps the very same `Map` passed to `fire` (identity is checked on
// `e.data`).
@TestOn('browser')
library;

import 'package:fabric_dart/src/observable.dart';
import 'package:test/test.dart';

/// PORT NOTE: JS binds `this` of the handler to the observable; Dart closures
/// are lexically scoped, so the "context" cases register a method tear-off of
/// the observable and record `this` from inside it.
class _ContextObservable extends Observable {
  Observable? context;
  bool eventFired = false;

  void handler(FabricEvent _) {
    context = this;
    eventFired = true;
  }
}

void main() {
  group('Observable', () {
    test('exists with expected methods', () {
      final o = Observable();
      expect(o.fire, isA<Function>());
      expect(o.on, isA<Function>());
      expect(o.once, isA<Function>());
      expect(o.off, isA<Function>());
    });

    test('fires events with on method', () {
      final foo = Observable();
      var eventFired = false;
      foo.on('bar:baz', (_) {
        eventFired = true;
      });
      foo.fire('bar:baz');
      expect(eventFired, isTrue);
    });

    test('fires events only once with once method', () {
      final foo = Observable();
      var eventFired = 0;
      foo.once('bar:baz', (_) {
        eventFired++;
      });
      foo.fire('bar:baz');
      expect(eventFired, 1);
      foo.fire('bar:baz');
      expect(eventFired, 1);
    });

    test('maintains correct context when using once', () {
      final foo = _ContextObservable();
      foo.once('bar:baz', foo.handler);
      foo.fire('bar:baz');
      expect(foo.eventFired, isTrue);
      expect(foo.context, same(foo));
    });

    test('registers multiple once handlers correctly', () {
      final foo = Observable();
      var eventFired = 0;
      var eventFired2 = 0;
      var eventFired3 = 0;
      final eventData = <String, dynamic>{'a': 'b', 'c': 'd'};

      foo.onceMany({
        'bar:baz': (_) {
          eventFired++;
        },
        'blah:blah': (_) {
          eventFired2++;
        },
        'blah:blah:bloo': (e) {
          eventFired3++;
          expect(e.data, equals(eventData));
          expect(e.data, same(eventData));
        },
      });

      foo.fire('bar:baz');
      expect(eventFired, 1);
      expect(eventFired2, 0);

      foo.fire('blah:blah');
      expect(eventFired, 1);
      expect(eventFired2, 1);

      foo.fire('bar:baz');
      foo.fire('blah:blah');
      expect(eventFired, 1);
      expect(eventFired2, 1);
      expect(eventFired3, 0);

      foo.fire('blah:blah:bloo', eventData);
      expect(eventFired3, 1);
    });

    test('unbinds events with off method', () {
      final foo = Observable();
      var eventFired = false;
      void handler(FabricEvent _) {
        eventFired = true;
      }

      foo.on('bar:baz', handler);
      foo.off('bar:baz', handler);
      foo.fire('bar:baz');
      expect(eventFired, isFalse);
    });

    test('unbinds all event handlers when off is called without handler', () {
      final foo = Observable();
      var eventFired = false, event2Fired = false;
      void handler(FabricEvent _) {
        eventFired = true;
      }

      void handler2(FabricEvent _) {
        event2Fired = true;
      }

      foo.on('bar:baz', handler);
      foo.on('bar:baz', handler2);
      foo.off('bar:baz');
      foo.fire('bar:baz');
      expect(eventFired, isFalse);
      expect(event2Fired, isFalse);

      foo.on('bar:baz', handler);
      foo.on('bar:baz', handler2);
      foo.offMany({'bar:baz': null});
      foo.fire('bar:baz');
      expect(eventFired, isFalse);
      expect(event2Fired, isFalse);
    });

    test('unbinds multiple event handlers', () {
      final foo = Observable();
      var eventFired = false, event2Fired = false;
      void handler(FabricEvent _) {
        eventFired = true;
      }

      void handler2(FabricEvent _) {
        event2Fired = true;
      }

      foo.onMany({'bar:baz': handler, 'blah:blah': handler2});
      foo.offMany({'bar:baz': handler, 'blah:blah': handler2});

      foo.fire('bar:baz');
      expect(eventFired, isFalse);
      foo.fire('blah:blah');
      expect(event2Fired, isFalse);
    });

    test('unbinds all events when off is called with no arguments', () {
      final foo = Observable();
      var eventFired = false, event2Fired = false;
      void handler(FabricEvent _) {
        eventFired = true;
      }

      void handler2(FabricEvent _) {
        event2Fired = true;
      }

      foo.onMany({'bar:baz': handler, 'blah:blah': handler2});
      foo.off();

      foo.fire('bar:baz');
      expect(eventFired, isFalse);
      foo.fire('blah:blah');
      expect(event2Fired, isFalse);
    });

    test('binds multiple event handlers with object syntax', () {
      final foo = Observable();
      var barBazFired = false;
      var blahBlahFired = false;
      var mooFired = false;

      foo.onMany({
        'bar:baz': (_) {
          barBazFired = true;
        },
        'blah:blah': (_) {
          blahBlahFired = true;
        },
        'moo': (_) {
          mooFired = true;
        },
      });

      foo.fire('bar:baz');
      foo.fire('blah:blah');
      foo.fire('moo');

      expect(barBazFired, isTrue);
      expect(blahBlahFired, isTrue);
      expect(mooFired, isTrue);
    });

    test('passes event options to handlers', () {
      final foo = Observable();
      Object? someValue;
      foo.on('foo:bar', (e) {
        someValue = e['value'];
      });
      foo.fire('foo:bar', {'value': 'sekret'});
      expect(someValue, 'sekret');
    });

    test('maintains correct context when firing events', () {
      final foo = _ContextObservable();
      foo.on('bar:baz', foo.handler);
      foo.fire('bar:baz');
      expect(foo.eventFired, isTrue);
      expect(foo.context, same(foo));
    });

    test('correctly handles removal of events during event execution', () {
      final foo = Observable();
      var event1Fired = false, event2Fired = false;
      var event3Fired = false, event4Fired = false;

      late final TEventCallback handler1;
      handler1 = (_) {
        event1Fired = true;
        foo.off('bar:baz', handler1);
      };
      void handler2(FabricEvent _) {
        event2Fired = true;
      }

      void handler3(FabricEvent _) {
        event3Fired = true;
      }

      void handler4(FabricEvent _) {
        event4Fired = true;
      }

      foo.on('bar:baz', handler1);
      foo.on('bar:baz', handler2);
      foo.on('bar:baz', handler3);
      foo.on('bar:baz', handler4);

      expect(foo.$$eventListeners['bar:baz']!.length, 4,
          reason: 'There should be 4 events registered now');

      foo.fire('bar:baz');

      expect(foo.$$eventListeners['bar:baz']!.length, 3,
          reason: 'There should be 3 events registered now');
      expect(event1Fired, isTrue, reason: 'Event 1 should fire');
      expect(foo.$$eventListeners['bar:baz'],
          equals(<TEventCallback>[handler2, handler3, handler4]),
          reason: 'There should be 3 events registered now');
      expect(event2Fired, isTrue, reason: 'Event 2 should fire');
      expect(event3Fired, isTrue, reason: 'Event 3 should fire');
      expect(event4Fired, isTrue, reason: 'Event 4 should fire');
    });

    test('correctly handles removal of events in inner loop', () {
      final foo = Observable();
      var event1Fired = 0, event2Fired = 0;
      var event3Fired = 0, event4Fired = 0;

      void handler2(FabricEvent _) {
        event2Fired++;
      }

      void handler3(FabricEvent _) {
        event3Fired++;
      }

      void handler4(FabricEvent _) {
        event4Fired++;
      }

      late final TEventCallback handler1;
      handler1 = (_) {
        event1Fired++;
        foo.off('bar:baz', handler1);
        expect(foo.$$eventListeners['bar:baz']!.length, 3,
            reason: 'There should be 3 handlers registered');
        expect(foo.$$eventListeners['bar:baz'],
            equals(<TEventCallback>[handler2, handler3, handler4]),
            reason: 'There should be 3 handlers registered');
        expect(event1Fired, 1, reason: 'Event 1 should fire once');
        expect(event2Fired, 0, reason: 'Event 2 should not be fired yet');
        expect(event3Fired, 0, reason: 'Event 3 should not be fired yet');
        expect(event4Fired, 0, reason: 'Event 4 should not be fired yet');
        foo.fire('bar:baz');
        expect(foo.$$eventListeners['bar:baz']!.length, 3,
            reason: 'There should be 3 handlers registered now');
      };

      foo.on('bar:baz', handler1);
      foo.on('bar:baz', handler2);
      foo.on('bar:baz', handler3);
      foo.on('bar:baz', handler4);

      foo.fire('bar:baz');

      expect(event1Fired, 1, reason: 'Event 1 should fire once');
      expect(event2Fired, 2, reason: 'Event 2 should fire twice');
      expect(event3Fired, 2, reason: 'Event 3 should fire twice');
      expect(event4Fired, 2, reason: 'Event 4 should fire twice');
    });

    test('allows adding events during event execution', () {
      final foo = Observable();
      var event1Fired = false, event2Fired = false;
      var event3Fired = false, event4Fired = false;

      void handler2(FabricEvent _) {
        event2Fired = true;
      }

      void handler3(FabricEvent _) {
        event3Fired = true;
      }

      void handler4(FabricEvent _) {
        event4Fired = true;
      }

      late final TEventCallback handler1;
      handler1 = (_) {
        event1Fired = true;
        foo.off('bar:baz', handler1);
        foo.on('bar:baz', handler3);
        foo.on('bar:baz', handler4);
      };

      foo.on('bar:baz', handler1);
      foo.on('bar:baz', handler2);

      foo.fire('bar:baz');

      expect(event1Fired, isTrue, reason: 'Event 1 should fire');
      expect(event2Fired, isTrue, reason: 'Event 2 should fire');
      expect(event3Fired, isFalse, reason: 'Event 3 should not fire');
      expect(event4Fired, isFalse, reason: 'Event 4 should not fire');

      foo.fire('bar:baz');

      expect(event3Fired, isTrue, reason: 'Event 3 should be fired now');
      expect(event4Fired, isTrue, reason: 'Event 4 should be fired now');
    });

    test('properly handles disposing of event handlers', () {
      final foo = Observable();
      final fired = List<bool>.filled(7, false);

      String getEventName(int index) => 'event${index + 1}';

      TEventCallback createHandler(int index) => (_) {
            fired[index] = true;
          };

      List<VoidFunction> attach() => [
            foo.on(getEventName(0), createHandler(0)),
            foo.on(getEventName(1), createHandler(1)),
            foo.once(getEventName(2), createHandler(2)),
            foo.onMany({
              getEventName(3): createHandler(3),
              getEventName(4): createHandler(4),
            }),
            foo.onceMany({
              getEventName(5): createHandler(5),
              getEventName(6): createHandler(6),
            }),
          ];

      var disposers = <VoidFunction>[];

      void fireAll() {
        for (var index = 0; index < fired.length; index++) {
          foo.fire(getEventName(index));
        }
      }

      void dispose() {
        for (final disposer in disposers) {
          disposer();
        }
      }

      // dispose before firing
      disposers = attach();
      dispose();
      fireAll();
      expect(fired, equals(List<bool>.filled(fired.length, false)));

      // dispose after firing
      disposers = attach();
      fireAll();
      expect(fired, equals(List<bool>.filled(fired.length, true)));
      fired.fillRange(0, fired.length, false);
      dispose();
      fireAll();
      expect(fired, equals(List<bool>.filled(fired.length, false)));
    });
  });
}
