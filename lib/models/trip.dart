class Location {
  final String city;
  final String address;
  final double? lat;
  final double? lng;

  Location({
    required this.city,
    required this.address,
    this.lat,
    this.lng,
  });

  factory Location.fromJson(Map<String, dynamic> json) {
    String cityVal = '';
    if (json['address'] is Map) {
      cityVal = json['address']['city'] ?? '';
    } else {
      cityVal = json['city'] ?? '';
    }

    return Location(
      city: cityVal,
      address: json['address'] is Map ? (json['address']['city'] ?? '') : (json['address'] ?? ''),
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
