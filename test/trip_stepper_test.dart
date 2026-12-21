import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/widgets/trip_stepper.dart';

Trip _trip({int pickups = 1, int dropoffs = 1, String status = '', String? source, String? label}) => Trip(
      id: 't1',
      tripId: 'TRIP-001',
      tripStatus: status,
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: List.generate(pickups, (i) => Location(city: 'P$i')),
      dropoffLocations: List.generate(dropoffs, (i) => Location(city: 'D$i')),
      client: ClientInfo(name: '', phone: ''),
      lastPointSource: source,
      lastPointLabel: label,
    );

const d = StepStatus.done, c = StepStatus.current, n = StepStatus.next, l = StepStatus.later;

void main() {
  group('stepStatesFor — same colours as the web stepper, one entry per buildTripFlow step', () {
    test('not started: only Trip Start is tappable', () {
      expect(stepStatesFor(_trip()), [n, l, l, l, l, l, l]);
      expect(stepStatesFor(_trip(status: 'in_transit')), [n, l, l, l, l, l, l]);
    });

    test('mid-trip: done, current, next, later', () {
      expect(stepStatesFor(_trip(status: 'loading')), [d, d, c, n, l, l, l]);
    });

    test('old build skipped the arrival: it still shows as done', () {
      expect(stepStatesFor(_trip(status: 'loading'))[1], d);
    });

    test('last drop offloaded: nothing is next — the fleet team sets the final leg', () {
      expect(stepStatesFor(_trip(status: 'offloading')), [d, d, d, d, d, c, l]);
    });

    test('an earlier drop offloaded: the next drop is next', () {
      final states = stepStatesFor(_trip(dropoffs: 2, status: 'offloading_1'));
      expect(states.sublist(4), [d, c, n, l, l]);
    });
  });

  group('statusCardCopy — the single entry after the last drop', () {
    test('offloaded, waiting for the fleet team', () {
      final copy = statusCardCopy(_trip(status: 'offloading'));
      expect(copy.title, 'Trip offloaded');
      expect(copy.detail, 'Waiting for the fleet team');
    });

    test('returning to the yard, with the yard when known', () {
      expect(statusCardCopy(_trip(status: 'returning')).title, 'Returning to yard');
      expect(statusCardCopy(_trip(status: 'returning', label: 'Lusaka (Warehouse)')).detail, 'Lusaka (Warehouse)');
    });

    test('repositioning: head to the next job pickup', () {
      final copy = statusCardCopy(_trip(status: 'repositioning', source: 'reassignment', label: 'Kitwe'));
      expect(copy.title, 'Repositioning');
      expect(copy.detail, 'Head to Kitwe');
      expect(statusCardCopy(_trip(status: 'repositioning')).detail, 'Head to the next pickup');
    });
  });
}
