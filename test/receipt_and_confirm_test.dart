import 'package:flutter_test/flutter_test.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/widgets/offloading_sheet.dart';

Trip _trip(List<String> pickupCities) => Trip(
      id: 't1',
      tripId: 'TRIP-001',
      tripStatus: '',
      cargoDetails: CargoDetails(commodity: '', weight: '', loadingDate: ''),
      pickupLocations: [for (final c in pickupCities) Location(city: c)],
      dropoffLocations: const [Location(city: 'Ndola')],
      client: ClientInfo(name: '', phone: ''),
    );

void main() {
  group('damage rows', () {
    test('rows with a quantity are sent; a blank amount stays empty, not 0', () {
      final r = damagesFromRows([('2 bags', '1500'), ('torn', ''), ('', '')]);
      expect(r.error, isNull);
      expect(r.damages, [
        {'quantity': '2 bags', 'amount': 1500.0},
        {'quantity': 'torn', 'amount': null},
      ]);
    });

    test('an amount without a quantity is an error, not silently dropped', () {
      final r = damagesFromRows([('', '700')]);
      expect(r.error, 'Enter the quantity for each damage that has an amount.');
      expect(r.damages, isEmpty);
    });

    test('an amount that is not a number is an error', () {
      expect(damagesFromRows([('2 bags', 'abc')]).error, 'Damage amount must be a number.');
      expect(damagesFromRows([('2 bags', '-5')]).error, 'Damage amount must be a number.');
    });

    test('thousands separators are accepted', () {
      expect(damagesFromRows([('2 bags', '1,500')]).damages.single['amount'], 1500.0);
    });
  });

  group('confirm message', () {
    test('Trip Start names the first pickup, like its button', () {
      final t = _trip(['Lusaka']);
      expect(confirmStepMessage(t, buildTripFlow(t).first), 'Start the trip to Lusaka?');
    });

    test('Trip Start without a pickup city still asks', () {
      final t = _trip(['']);
      expect(confirmStepMessage(t, buildTripFlow(t).first), 'Mark this trip as "Trip Start"?');
    });

    test('a stop step names its stop', () {
      final t = _trip(['Lusaka']);
      expect(confirmStepMessage(t, buildTripFlow(t)[2]), 'Mark this trip as "Loading" at Lusaka?');
    });
  });
}
