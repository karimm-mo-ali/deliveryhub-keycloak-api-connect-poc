import 'dart:async';

/// Guarantees that no matter how many requests hit a 401 at the same
/// moment, exactly ONE token-refresh operation runs at a time.
///
/// This is the piece that implements:
///
///   Request A ─┐
///   Request B ─┼──> ONE refresh request ──> retry requests
///   Request C ─┘
///
/// How it works: the first caller to arrive starts the refresh and stores
/// the in-flight [Future] as a [Completer]. Every other caller that shows
/// up while a refresh is already running just awaits that same
/// [Completer] instead of starting its own — so `refreshFn` itself is
/// invoked at most once per "refresh episode".
class TokenRefreshCoordinator {
  Completer<bool>? _inFlight;

  /// Returns true if the refresh succeeded, false otherwise. `refreshFn`
  /// should return true on success / false on failure and must not throw
  /// (catch internally) — the interceptor treats a thrown error the same
  /// as `false`.
  Future<bool> refresh(Future<bool> Function() refreshFn) async {
    final existing = _inFlight;
    if (existing != null && !existing.isCompleted) {
      // A refresh is already running — piggyback on it instead of
      // firing a second /token request.
      return existing.future;
    }

    final completer = Completer<bool>();
    _inFlight = completer;

    try {
      final success = await refreshFn();
      if (!completer.isCompleted) completer.complete(success);
      return success;
    } catch (_) {
      if (!completer.isCompleted) completer.complete(false);
      return false;
    } finally {
      // Only clear if we're still the "current" episode — avoids a race
      // where a brand-new refresh started right after this one clears
      // the wrong reference.
      if (identical(_inFlight, completer)) {
        _inFlight = null;
      }
    }
  }

  bool get isRefreshing => _inFlight != null && !_inFlight!.isCompleted;
}
