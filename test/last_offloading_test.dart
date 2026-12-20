import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';

Trip _trip({required int pickups, required int dropoffs}) => Trip(
      id: 't1',
      tripId: 'TRIP-001',
      tripStatus: 'started',
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: List.generate(pickups, (i) => Location(city: 'P$i')),
      dropoffLocations: List.generate(dropoffs, (i) => Location(city: 'D$i')),
      client: ClientInfo(name: '', phone: ''),
    );

void main() {
  group('isLastOffloadingStep (same rule as backend/fleet isLastOffloading)', () {
    test('single pickup, single drop: plain "offloading" is last', () {
      final t = _trip(pickups: 1, dropoffs: 1);
      expect(isLastOffloadingStep(t, 'offloading'), isTrue);
      expect(isLastOffloadingStep(t, 'offloading_1'), isFalse);
    });

    test('2 pickups, 2 drops (screenshot trip): only offloading_2 is last', () {
      final t = _trip(pickups: 2, dropoffs: 2);
      expect(isLastOffloadingStep(t, 'offloading_1'), isFalse); // Offload C
      expect(isLastOffloadingStep(t, 'offloading_2'), isTrue); // Offload D
    });

    test('2 pickups, 1 drop: suffix still used, offloading_1 is last', () {
      final t = _trip(pickups: 2, dropoffs: 1);
      expect(isLastOffloadingStep(t, 'offloading_1'), isTrue);
      expect(isLastOffloadingStep(t, 'offloading'), isFalse);
    });

    test('1 pickup, 3 drops: only offloading_3 is last', () {
      final t = _trip(pickups: 1, dropoffs: 3);
      expect(isLastOffloadingStep(t, 'offloading_1'), isFalse);
      expect(isLastOffloadingStep(t, 'offloading_2'), isFalse);
      expect(isLastOffloadingStep(t, 'offloading_3'), isTrue);
    });

    test('ids from buildTripFlow agree: exactly one offloading step is last', () {
      for (final shape in [[1, 1], [2, 2], [1, 3], [3, 1]]) {
        final t = _trip(pickups: shape[0], dropoffs: shape[1]);
        final lastOnes = buildTripFlow(t)
            .where((s) => s.id.startsWith('offloading') && isLastOffloadingStep(t, s.id))
            .toList();
        expect(lastOnes.length, 1, reason: 'shape $shape');
      }
    });

    test('non-offloading statuses are never last offloading', () {
      final t = _trip(pickups: 2, dropoffs: 2);
      for (final s in ['reached_2', 'returning', 'repositioning', 'completed']) {
        expect(isLastOffloadingStep(t, s), isFalse, reason: s);
      }
    });
  });
}
