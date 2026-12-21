import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/widgets/trip_stepper.dart';

Trip _trip(String id, {String status = '', List<String> pickups = const ['Serenje'], List<EmptyLeg> legs = const []}) => Trip(
      id: id,
      tripId: id,
      tripStatus: status,
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: [for (final c in pickups) Location(city: c)],
      dropoffLocations: const [Location(city: 'Chibombo')],
      client: ClientInfo(name: '', phone: ''),
      emptyLegs: legs,
    );

void main() {
  test('empty legs come with the trip, before or after its stops', () {
    final t = Trip.fromJson({
      '_id': 'b1',
      'tripId': 'TRIP-019',
      'emptyLegs': [
        {'place': 'after', 'label': 'Empty · Transit', 'from': 'Kabwe', 'to': 'Serenje'},
        {'place': 'before', 'label': 'Empty · Dispatch', 'from': 'Lusaka', 'to': 'Kabwe'},
      ],
    });
    expect(t.emptyLegs.map((l) => '${l.before} ${l.label} ${l.from}->${l.to}').toList(), [
      'false Empty · Transit Kabwe->Serenje',
      'true Empty · Dispatch Lusaka->Kabwe',
    ]);
    expect(Trip.fromJson({'_id': 'b2'}).emptyLegs, isEmpty);
  });

  test('the next job button names its pickup and trip', () {
    expect(nextJobStartLabel(_trip('TRIP-024')), 'Reached Serenje — Start TRIP-024');
    expect(nextJobStartLabel(_trip('TRIP-024', pickups: const [''])), 'Start TRIP-024');
    expect(nextJobConfirmMessage(_trip('TRIP-024')), 'Start TRIP-024 at Serenje?');
  });

  test('with a next job, the current trip card says where to head', () {
    final next = _trip('TRIP-024');
    expect(statusCardCopy(_trip('TRIP-019', status: 'offloading'), nextJob: next).detail, 'Next job: head to Serenje');
    expect(statusCardCopy(_trip('TRIP-019', status: 'returning'), nextJob: next).detail, 'Next job: head to Serenje');
    expect(statusCardCopy(_trip('TRIP-019', status: 'offloading')).detail, 'Waiting for the fleet team');
  });
}
