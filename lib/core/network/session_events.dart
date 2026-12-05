import 'dart:async';

/// Lets the network layer tell the auth layer "the session is dead"
/// without core depending on any feature.
class SessionEvents {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get expired => _controller.stream;

  void notifyExpired() {
    if (!_controller.isClosed) _controller.add(null);
  }

  void dispose() => _controller.close();
}
