import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';

Trip _trip({
  int pickups = 1,
  int dropoffs = 1,
  String status = '',
  String? lastPointSource,
  String? lastPointLabel,
}) =>
    Trip(
      id: 't1',
      tripId: 'TRIP-001',
      tripStatus: status,
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: List.generate(pickups, (i) => Location(city: 'P$i')),
      dropoffLocations: List.generate(dropoffs, (i) => Location(city: 'D$i')),
      client: ClientInfo(name: '', phone: ''),
      lastPointSource: lastPointSource,
      lastPointLabel: lastPointLabel,
    );

List<String> _driverLabels(Trip t) =>
    buildTripFlow(t).where((s) => !isFinalLegStep(s)).map((s) => s.label).toList();

void main() {
  group('buildTripFlow labels match the web job view', () {
    test('single stop', () {
      expect(_driverLabels(_trip()), [
        'Trip Start',
        'Reached Pickup',
        'Loading',
        'Departed',
        'Reached',
        'Offloaded',
      ]);
    });

    test('multi-stop letters run across pickups then drops', () {
      final labels = _driverLabels(_trip(pickups: 2, dropoffs: 2));
      expect(labels, [
        'Trip Start',
        'A · Arrived',
        'A · Load',
        'A · Depart',
        'B · Arrived',
        'B · Load',
        'B · Depart',
        'C · Reached',
        'C · Offloaded',
        'D · Reached',
        'D · Offloaded',
      ]);
    });

    test('no stop rows means one pickup and one drop, unsuffixed', () {
      final ids = buildTripFlow(_trip(pickups: 0, dropoffs: 0)).map((s) => s.id).toList();
      expect(ids, ['started', 'arrived', 'loading', 'departed', 'reached', 'offloading', 'returning']);
    });
  });

  group('nextDriverStep', () {
    test('blank, pending or unknown status means Trip Start is next, as on the web', () {
      for (final s in ['', 'pending', 'in_transit']) {
        expect(nextDriverStep(_trip(status: s))?.id, 'started', reason: s);
      }
    });

    test('ignores case and padding', () {
      expect(nextDriverStep(_trip(status: ' Loading '))?.id, 'departed');
    });

    test('the step after the current one', () {
      expect(nextDriverStep(_trip(status: 'started'))?.id, 'arrived');
      expect(nextDriverStep(_trip(status: 'reached'))?.id, 'offloading');
      expect(nextDriverStep(_trip(dropoffs: 2, status: 'offloading_1'))?.id, 'reached_2');
    });

    test('nothing for the driver once the last drop is done or the fleet team has it', () {
      expect(nextDriverStep(_trip(status: 'offloading')), isNull);
      expect(nextDriverStep(_trip(dropoffs: 2, status: 'offloading_2')), isNull);
      expect(nextDriverStep(_trip(status: 'returning')), isNull);
      expect(nextDriverStep(_trip(status: 'repositioning', lastPointSource: 'reassignment')), isNull);
      expect(nextDriverStep(_trip(status: 'completed')), isNull);
    });
  });

  group('tripStage', () {
    test('running until the LAST drop is offloaded', () {
      expect(tripStage(_trip(status: 'reached')), TripStage.running);
      expect(tripStage(_trip(dropoffs: 2, status: 'offloading_1')), TripStage.running);
      expect(tripStage(_trip(status: 'offloading')), TripStage.offloaded);
      expect(tripStage(_trip(dropoffs: 2, status: 'offloading_2')), TripStage.offloaded);
    });

    test('final legs set by the fleet team', () {
      expect(tripStage(_trip(status: 'Returning')), TripStage.returning);
      expect(tripStage(_trip(status: 'repositioning')), TripStage.repositioning);
    });
  });

  test('truck number comes from the assignment the trips API sends', () {
    final t = Trip.fromJson({'_id': 'b1', 'tripId': 'T-1'}, truckNumber: 'ABZ 1234');
    expect(t.truckNumber, 'ABZ 1234');
    expect(Trip.fromJson({'_id': 'b1'}).truckNumber, '');
  });

  test('client phone comes from the backend "contact" field', () {
    expect(ClientInfo.fromJson({'name': 'X', 'contact': '097'}).phone, '097');
    expect(ClientInfo.fromJson({'name': 'X', 'phone': '096'}).phone, '096');
  });
}
