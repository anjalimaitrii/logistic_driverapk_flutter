class Location {
  final String city;
  final String? plotNo;
  final String? street;
  final String? state;
  final String? country;
  final String contactPerson;
  final String contactNumber;

  const Location({
    required this.city,
    this.plotNo,
    this.street,
    this.state,
    this.country,
    this.contactPerson = '',
    this.contactNumber = '',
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
      name: (json['name'] ?? '').toString(),
      // The backend's Client stores the number as `contact`.
      phone: (json['contact'] ?? json['phone'] ?? '').toString(),
    );
  }
}

/// An empty run in a trip's route, placed as on the web job view: before the
/// first pickup ([before]) or after the last drop. No money — only where to drive.
class EmptyLeg {
  final bool before;

  /// 'dispatch' (yard → first pickup: the trip starts at the yard),
  /// 'transit' (between two jobs) or 'return' (back to the yard).
  final String kind;
  final String label; // 'Empty · Dispatch' | 'Empty · Transit' | 'Empty · Return'
  final String from;
  final String to;

  const EmptyLeg({required this.before, this.kind = 'transit', required this.label, required this.from, required this.to});

  factory EmptyLeg.fromJson(Map<String, dynamic> json) => EmptyLeg(
        before: json['place'] == 'before',
        kind: (json['kind'] ?? 'transit').toString(),
        label: (json['label'] ?? 'Empty · Transit').toString(),
        from: (json['from'] ?? '').toString(),
        to: (json['to'] ?? '').toString(),
      );
}

class Trip {
  final String id;
  final String tripId;
  String tripStatus;
  final CargoDetails cargoDetails;
  final List<Location> pickupLocations;
  final List<Location> dropoffLocations;
  final ClientInfo client;

  /// The truck on this job (from the assignment), empty when unknown.
  final String truckNumber;

  /// Where this trip actually ends. Normally the yard, but when a driver is
  /// handed a new job mid-return the trip is retargeted to that job's pickup —
  /// and its final leg becomes "repositioning" rather than "returning".
  final String? lastPointLabel;
  final String? lastPointSource; // 'warehouse' | 'reassignment'

  /// Empty runs the truck drives as part of this trip (see [EmptyLeg]).
  final List<EmptyLeg> emptyLegs;

  Trip({
    required this.id,
    required this.tripId,
    required this.tripStatus,
    required this.cargoDetails,
    required this.pickupLocations,
    required this.dropoffLocations,
    required this.client,
    this.truckNumber = '',
    this.lastPointLabel,
    this.lastPointSource,
    this.emptyLegs = const [],
  });


  /// True once this trip has been diverted to another job's pickup.
  bool get isDiverted => lastPointSource == 'reassignment';

  factory Trip.fromJson(Map<String, dynamic> json, {String? truckNumber}) {
    var pickups = (json['pickupLocations'] as List?)
            ?.map((e) => Location.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];
    var dropoffs = (json['dropoffLocations'] as List?)
            ?.map((e) => Location.fromJson(e as Map<String, dynamic>))
            .toList() ??
        [];

    final lastPoint = json['lastPoint'] as Map<String, dynamic>?;

    return Trip(
      id: json['_id'] ?? json['id'] ?? '',
      tripId: json['tripId'] ?? '',
      tripStatus: json['tripStatus'] ?? 'pending',
      cargoDetails: CargoDetails.fromJson(json['cargoDetails'] ?? {}),
      pickupLocations: pickups,
      dropoffLocations: dropoffs,
      client: ClientInfo.fromJson(json['clientId'] is Map ? Map<String, dynamic>.from(json['clientId']) : {}),
      truckNumber: truckNumber ?? '',
      lastPointLabel: lastPoint?['label'] as String?,
      lastPointSource: lastPoint?['source'] as String?,
      emptyLegs: [
        for (final leg in (json['emptyLegs'] as List?) ?? const [])
          if (leg is Map) EmptyLeg.fromJson(Map<String, dynamic>.from(leg)),
      ],
    );
  }
}

/// One controllable step in a trip's lifecycle. Mirrors the admin frontend's
/// per-stop status scheme so a driver sees the same granularity.
class TripStep {
  /// Lowercase id the backend stores in `tripStatus`
  /// (e.g. 'started', 'loading_1', 'offloading_2', 'returning', 'completed').
  final String id;

  /// Label exactly as the web job view shows it, e.g. 'Trip Start',
  /// 'A · Load', 'C · Offloaded'.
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

/// Builds the ordered status flow for a trip, expanding one
/// Arrived+Loading+Departed triple per pickup and one Reached+Offloading pair
/// per dropoff:
///
///   started → arrived_1 → loading_1 → departed_1 → arrived_2 …
///           → reached_1 → offloading_1 → reached_2 → offloading_2 …
///           → returning | repositioning → completed
///
/// `arrived_n` exists because a trip often begins at the yard and drives empty
/// to the pickup; that leg is a step of its own rather than something hidden
/// between "started" and "loading". Pickups now mirror dropoffs, which already
/// had an arrival step (`reached_n`) before their action step.
///
/// The final leg is `repositioning` once the trip has been diverted to another
/// job's pickup — calling it `returning` pointed the driver at the yard, which
/// is not where they are going.
///
/// With a single pickup and single dropoff the ids drop the `_n` suffix
/// ('arrived', 'loading', 'departed', 'reached', 'offloading') — identical to
/// what the admin panel builds and what the backend expects.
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
      id: multi ? 'arrived_${i + 1}' : 'arrived',
      label: multi ? '$l · Arrived' : 'Reached Pickup',
      location: pickups[i],
      stopLabel: l,
      isPickup: true,
    ));
    steps.add(TripStep(
      id: multi ? 'loading_${i + 1}' : 'loading',
      label: multi ? '$l · Load' : 'Loading',
      location: pickups[i],
      stopLabel: l,
      isPickup: true,
    ));
    steps.add(TripStep(
      id: multi ? 'departed_${i + 1}' : 'departed',
      label: multi ? '$l · Depart' : 'Departed',
      location: pickups[i],
      stopLabel: l,
      isPickup: true,
    ));
  }

  for (var i = 0; i < dropoffs.length; i++) {
    final l = label(pickups.length + i);
    steps.add(TripStep(
      id: multi ? 'reached_${i + 1}' : 'reached',
      label: multi ? '$l · Reached' : 'Reached',
      location: dropoffs[i],
      stopLabel: l,
      isDropoff: true,
    ));
    steps.add(TripStep(
      id: multi ? 'offloading_${i + 1}' : 'offloading',
      label: multi ? '$l · Offloaded' : 'Offloaded',
      location: dropoffs[i],
      stopLabel: l,
      isDropoff: true,
    ));
  }

  // The final unladen leg stays in the ORDER but is never drawn as a tappable
  // step — ops sets it from the jobs list, because at offloading time nobody
  // knows yet whether the truck heads home or is handed a new job. Keeping it
  // here is what stops Completed becoming available the moment cargo is off:
  // the trip is not over just because the truck is empty.
  steps.add(trip.isDiverted
      ? const TripStep(id: 'repositioning', label: 'Repositioning')
      : const TripStep(id: 'returning', label: 'Returning'));
  // No Completed step: the fleet team records completion (the backend rejects it
  // from the driver app), so the flow ends at the final unladen leg.
  return steps;
}

/// True for the final unladen leg, which is rendered as a banner rather than a
/// step the driver taps.
bool isFinalLegStep(TripStep step) =>
    step.id == 'returning' || step.id == 'repositioning';

/// True when [statusId] is the offloading at the LAST drop: all cargo is off.
/// Same rule as the backend and the fleet panel (`isLastOffloading`). Only this
/// step asks for the offloading receipt (DO numbers, damages, documents); an
/// earlier drop on a multi-drop trip is confirmed like any other step.
bool isLastOffloadingStep(Trip trip, String statusId) {
  final pickups = trip.pickupLocations.isNotEmpty ? trip.pickupLocations.length : 1;
  final dropoffs = trip.dropoffLocations.isNotEmpty ? trip.dropoffLocations.length : 1;
  final bool multi = pickups > 1 || dropoffs > 1;
  return statusId.trim().toLowerCase() == (multi ? 'offloading_$dropoffs' : 'offloading');
}

/// Where a trip stands for the driver. Only [running] has steps left to tap;
/// from the last drop on, the fleet team moves the trip from the web panel.
enum TripStage { running, offloaded, returning, repositioning }

TripStage tripStage(Trip trip) {
  final status = trip.tripStatus.trim().toLowerCase();
  if (status == 'repositioning') return TripStage.repositioning;
  if (status == 'returning') return TripStage.returning;
  if (isLastOffloadingStep(trip, status)) return TripStage.offloaded;
  return TripStage.running;
}

/// The one step the driver may tap now, or null when nothing is left for them.
/// A blank or unknown status reads as "not started" — the web does the same.
TripStep? nextDriverStep(Trip trip) {
  final status = trip.tripStatus.trim().toLowerCase();
  if (status == 'completed' || tripStage(trip) != TripStage.running) return null;
  final flow = buildTripFlow(trip);
  final next = flow.indexWhere((s) => s.id == status) + 1;
  if (next >= flow.length || isFinalLegStep(flow[next])) return null;
  return flow[next];
}

/// The question asked before a step is saved. Trip Start names where the trip
/// is heading — the first pickup, the city its button shows — and every stop
/// step names its stop.
String confirmStepMessage(Trip trip, TripStep step) {
  if (step.id == 'started') {
    final yard = _dispatchFrom(trip);
    if (yard.isNotEmpty) return 'Start the trip from $yard?';
    final city = trip.pickupLocations.isEmpty ? '' : trip.pickupLocations.first.city.trim();
    if (city.isNotEmpty) return 'Start the trip to $city?';
  }
  final city = step.location?.city.trim() ?? '';
  return 'Mark this trip as "${step.label}"${city.isEmpty ? '' : ' at $city'}?';
}

/// The button on the next job: arriving at its pickup is when it starts.
String nextJobStartLabel(Trip next) {
  final city = next.pickupLocations.isEmpty ? '' : next.pickupLocations.first.city.trim();
  return city.isEmpty ? 'Start ${next.tripId}' : 'Reached $city — Start ${next.tripId}';
}

/// The question asked before the next job is started.
String nextJobConfirmMessage(Trip next) {
  final city = next.pickupLocations.isEmpty ? '' : next.pickupLocations.first.city.trim();
  return city.isEmpty ? 'Start ${next.tripId}?' : 'Start ${next.tripId} at $city?';
}


String _dispatchFrom(Trip trip) {
  for (final leg in trip.emptyLegs) {
    if (leg.before && leg.kind == 'dispatch' && leg.from.trim().isNotEmpty) return leg.from.trim();
  }
  return '';
}

/// Where Trip Start happens — the web's rule: the yard when the accountant
/// marked the trip as starting from the warehouse (its dispatch leg), else the
/// first pickup.
String tripStartPlace(Trip trip) {
  final yard = _dispatchFrom(trip);
  if (yard.isNotEmpty) return yard;
  return trip.pickupLocations.isEmpty ? '' : trip.pickupLocations.first.city.trim();
}
