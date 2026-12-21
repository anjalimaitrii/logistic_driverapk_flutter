import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';

Trip _trip({List<EmptyLeg> legs = const []}) => Trip(
      id: 't27',
      tripId: 'TRIP-027',
      tripStatus: '',
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: const [Location(city: 'Chibombo')],
      dropoffLocations: const [Location(city: 'Serenje')],
      client: ClientInfo(name: '', phone: ''),
      emptyLegs: legs,
    );

const _fromWarehouse = EmptyLeg(before: true, kind: 'dispatch', label: 'Empty · Dispatch', from: 'Lusaka', to: 'Chibombo');

void main() {
  test('the leg type comes with each empty leg', () {
    final legs = Trip.fromJson({
      '_id': 'b',
      'emptyLegs': [
        {'place': 'before', 'kind': 'dispatch', 'label': 'Empty · Dispatch', 'from': 'Lusaka', 'to': 'Chibombo'},
        {'place': 'after', 'label': 'Empty · Transit', 'from': 'A', 'to': 'B'},
      ],
    }).emptyLegs;
    expect(legs.map((l) => l.kind).toList(), ['dispatch', 'transit']);
  });

  test('a trip that starts from the warehouse starts there, as on the web', () {
    expect(tripStartPlace(_trip(legs: const [_fromWarehouse])), 'Lusaka');
    expect(tripStartPlace(_trip()), 'Chibombo');
  });

  test('the Trip Start question names the warehouse when the trip starts there', () {
    final withDispatch = _trip(legs: const [_fromWarehouse]);
    expect(confirmStepMessage(withDispatch, buildTripFlow(withDispatch).first), 'Start the trip from Lusaka?');
    final plain = _trip();
    expect(confirmStepMessage(plain, buildTripFlow(plain).first), 'Start the trip to Chibombo?');
  });
}
