import 'dart:async';

/// Decouples the networking layer (which detects "refresh failed, session
/// is dead") from the auth feature (which owns what happens next — clear
/// state, navigate to login). [AuthInterceptor] only ever calls
/// [notify]; [AuthCubit] is the sole subscriber via [stream].
class SessionExpiryNotifier {
  final _controller = StreamController<void>.broadcast();

  Stream<void> get stream => _controller.stream;

  void notify() {
    if (!_controller.isClosed) _controller.add(null);
  }

  void dispose() => _controller.close();
}
