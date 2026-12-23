import 'dart:async';

/// Runs asynchronous read-modify-write actions one after another, so a later
/// write can never be built on stale data while an earlier one is in flight.
class SerialQueue {
  Future<void>? _inFlight;

  Future<T> run<T>(Future<T> Function() action) async {
    final prev = _inFlight;
    final completer = Completer<void>();
    _inFlight = completer.future;
    try {
      if (prev != null) await prev;
      return await action();
    } finally {
      completer.complete();
      if (identical(_inFlight, completer.future)) _inFlight = null;
    }
  }
}
