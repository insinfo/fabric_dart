// Port of fabric.js `src/util/internals/console.ts`.

import 'dart:js_interop';

import 'package:web/web.dart' as web;

/// TS: `log(severity: 'log' | 'warn' | 'error', ...optionalParams)`
void log(String severity, [Object? a, Object? b, Object? c]) {
  final parts = <Object?>['fabric', a, b, c]..removeWhere((p) => p == null);
  final message = parts.join(' ').toJS;
  switch (severity) {
    case 'warn':
      web.console.warn(message);
      break;
    case 'error':
      web.console.error(message);
      break;
    default:
      web.console.log(message);
  }
}

class FabricError implements Exception {
  FabricError([String? message]) : message = 'fabric: $message';

  final String message;

  @override
  String toString() => message;
}

class SignalAbortedError extends FabricError {
  SignalAbortedError(String context)
      : super("$context 'options.signal' is in 'aborted' state");
}
