class Location {
  final String city;
  final String? plotNo;
  final String? street;
  final String? state;
  final String? country;
  final String contactPerson;
  final String contactNumber;
  final double? lat;
  final double? lng;

  const Location({
    required this.city,
    this.plotNo,
    this.street,
    this.state,
    this.country,
    this.contactPerson = '',
    this.contactNumber = '',
    this.lat,
    this.lng,
  });

  /// Full human-readable address, e.g.
  /// "5A, ganga vihar, Lusaka, Lusaka Province, Zambia".
  String get fullAddress {
    final parts = [plotNo, street, city, state, country]
        .map((p) => (p ?? '').trim())
        .where((p) => p.isNotEmpty)
        .toList();
    return parts.isEmpty ? 'Address not available' : parts.join(', ');
  }

  factory Location.fromJson(Map<String, dynamic> json) {
    final addr = json['address'] is Map
        ? Map<String, dynamic>.from(json['address'] as Map)
        : <String, dynamic>{};
    String pick(String key) => (addr[key] ?? json[key] ?? '').toString();
    return Location(
      city: pick('city'),
      plotNo: pick('plotNo'),
      street: pick('street'),
      state: pick('state'),
      country: pick('country'),
      contactPerson: (json['contactPerson'] ?? '').toString(),
      contactNumber: (json['contactNumber'] ?? '').toString(),
      lat: (json['lat'] as num?)?.toDouble(),
      lng: (json['lng'] as num?)?.toDouble(),
    );
  }
}

class CargoDetails {
  final String commodity;
  final String weight;
  final String loadingDate;

  CargoDetails({
    required this.commodity,
    required this.weight,
    required this.loadingDate,
  });

  /// Weight with its unit, e.g. "100 kg" (empty when no weight is set).
  String get weightLabel => weight.trim().isEmpty ? '' : '${weight.trim()} kg';

  factory CargoDetails.fromJson(Map<String, dynamic> json) {
    String commodityVal = '';
    if (json['goodsType'] is List) {
      commodityVal = (json['goodsType'] as List).join(', ');
    } else if (json['goodsType'] is String) {
      commodityVal = json['goodsType'];
    } else {
      commodityVal = json['commodity'] ?? '';
    }

    return CargoDetails(
      commodity: commodityVal,
      weight: json['weight']?.toString() ?? '',
      loadingDate: json['loadingDate'] ?? '',
    );
  }
}

class ClientInfo {
  final String name;
  final String phone;

  ClientInfo({
    required this.name,
    required this.phone,
  });

  factory ClientInfo.fromJson(Map<String, dynamic> json) {
    return ClientInfo(
      name: json['name'] ?? '',
      phone: json['phone'] ?? '',
    );
  }
}

class Trip {
  final String id;
  final String tripId;
  String tripStatus;
  final CargoDetails cargoDetails;
  final List<Location> pickupLocations;
  final List<Location> dropoffLocations;
  final double finalAmount;
  final double advancePaid;
  final ClientInfo client;

  Trip({
    required this.id,
    required this.tripId,
    required this.tripStatus,
    required this.cargoDetails,
    required this.pickupLocations,
    required this.dropoffLocations,
    required this.finalAmount,
    required this.advancePaid,
    required this.client,
  });

  double get balance => finalAmount - advancePaid;

  factory Trip.fromJson(Map<String, dynamic> json) {
    var pickups = (json['pickupLocations'] as List?)
            ?.map((e) => Location.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
    var dropoffs = (json['dropoffLocations'] as List?)
            ?.map((e) => Location.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    return Trip(
      id: json['_id'] ?? json['id'] ?? '',
      tripId: json['tripId'] ?? '',
      tripStatus: json['tripStatus'] ?? 'pending',
      cargoDetails: CargoDetails.fromJson(json['cargoDetails'] ?? {}),
      pickupLocations: pickups,
      dropoffLocations: dropoffs,
      finalAmount: (json['finalAmount'] as num?)?.toDouble() ?? 0.0,
      advancePaid: (json['advancePaid'] as num?)?.toDouble() ?? 0.0,
      client: ClientInfo.fromJson(json['clientId'] ?? {}),
    );
  }
}

/// One controllable step in a trip's lifecycle. Mirrors the admin frontend's
/// per-stop status scheme so a driver sees the same granularity.
class TripStep {
  /// Lowercase id the backend stores in `tripStatus`
  /// (e.g. 'started', 'loading_1', 'offloading_2', 'returning', 'completed').
  final String id;

  /// Human label, e.g. 'Trip Start', 'Loading A', 'Reached C'.
  final String label;

  /// The pickup/dropoff stop this step acts on (null for started/returning/
  /// completed), so the UI can show its full address.
  final Location? location;

  /// The A/B/C… label of [location], empty for non-stop steps.
  final String stopLabel;

  final bool isPickup;
  final bool isDropoff;

  const TripStep({
    required this.id,
    required this.label,
    this.location,
    this.stopLabel = '',
    this.isPickup = false,
    this.isDropoff = false,
  });
}

/// Builds the ordered status flow for a trip, expanding one Loading+Departed
/// pair per pickup and one Reached+Offloading pair per dropoff:
///
///   started → loading_1 → departed_1 → loading_2 → departed_2 …
///           → reached_1 → offloading_1 → reached_2 → offloading_2 …
///           → returning → completed
///
/// With a single pickup and single dropoff the ids drop the `_n` suffix
/// ('loading', 'departed', 'reached', 'offloading') — identical to the
/// original single-stop flow and to what the backend expects.
List<TripStep> buildTripFlow(Trip trip) {
  final pickups =
      trip.pickupLocations.isNotEmpty ? trip.pickupLocations : const [Location(city: '')];
  final dropoffs =
      trip.dropoffLocations.isNotEmpty ? trip.dropoffLocations : const [Location(city: '')];
  final bool multi = pickups.length > 1 || dropoffs.length > 1;

  String label(int idx) => String.fromCharCode(65 + idx); // A, B, C…

  final steps = <TripStep>[
    const TripStep(id: 'started', label: 'Trip Start'),
  ];

  for (var i = 0; i < pickups.length; i++) {
    final l = label(i);
    steps.add(TripStep(
      id: multi ? 'loading_${i + 1}' : 'loading',
      label: multi ? 'Loading $l' : 'Loading',
      location: pickups[i],
      stopLabel: l,
      isPickup: true,
    ));
    steps.add(TripStep(
      id: multi ? 'departed_${i + 1}' : 'departed',
      label: multi ? 'Departed $l' : 'Departed',
      location: pickups[i],
      stopLabel: l,
      isPickup: true,
    ));
  }

  for (var i = 0; i < dropoffs.length; i++) {
    final l = label(pickups.length + i);
    steps.add(TripStep(
      id: multi ? 'reached_${i + 1}' : 'reached',
      label: multi ? 'Reached $l' : 'Reached',
      location: dropoffs[i],
      stopLabel: l,
      isDropoff: true,
    ));
    steps.add(TripStep(
      id: multi ? 'offloading_${i + 1}' : 'offloading',
      label: multi ? 'Offload $l' : 'Offloading',
      location: dropoffs[i],
      stopLabel: l,
      isDropoff: true,
    ));
  }

  steps.add(const TripStep(id: 'returning', label: 'Returning'));
  steps.add(const TripStep(id: 'completed', label: 'Completed'));
  return steps;
}
