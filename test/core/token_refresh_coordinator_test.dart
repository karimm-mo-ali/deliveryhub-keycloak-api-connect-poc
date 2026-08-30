import 'package:flutter_test/flutter_test.dart';

import 'package:delivery_hub/core/network/token_refresh_coordinator.dart';

void main() {
  group('TokenRefreshCoordinator', () {
    test('collapses N concurrent refresh calls into exactly one execution', () async {
      final coordinator = TokenRefreshCoordinator();
      var executionCount = 0;

      Future<bool> refreshFn() async {
        executionCount++;
        // Simulate a real network round-trip so the other "requests"
        // below actually overlap with this one in time.
        await Future.delayed(const Duration(milliseconds: 50));
        return true;
      }

      // Simulate 5 requests all hitting 401 at the same moment.
      final results = await Future.wait([
        coordinator.refresh(refreshFn),
        coordinator.refresh(refreshFn),
        coordinator.refresh(refreshFn),
        coordinator.refresh(refreshFn),
        coordinator.refresh(refreshFn),
      ]);

      expect(executionCount, 1,
          reason: 'Only one refresh() should actually run the token exchange');
      expect(results, everyElement(isTrue));
    });

    test('a new refresh episode runs again after the previous one completes', () async {
      final coordinator = TokenRefreshCoordinator();
      var executionCount = 0;

      Future<bool> refreshFn() async {
        executionCount++;
        return true;
      }

      await coordinator.refresh(refreshFn);
      await coordinator.refresh(refreshFn);

      expect(executionCount, 2,
          reason: 'Sequential (non-overlapping) refreshes are independent episodes');
    });

    test('propagates failure to every waiting caller', () async {
      final coordinator = TokenRefreshCoordinator();

      Future<bool> failingRefresh() async {
        await Future.delayed(const Duration(milliseconds: 20));
        return false;
      }

      final results = await Future.wait([
        coordinator.refresh(failingRefresh),
        coordinator.refresh(failingRefresh),
        coordinator.refresh(failingRefresh),
      ]);

      expect(results, everyElement(isFalse));
    });

    test('a thrown exception in refreshFn resolves as false, not a crash', () async {
      final coordinator = TokenRefreshCoordinator();

      Future<bool> throwingRefresh() async {
        throw Exception('network down');
      }

      final result = await coordinator.refresh(throwingRefresh);
      expect(result, isFalse);
    });
  });
}
