import 'package:logistic_driverapk_flutter/models/driver.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';

final Driver mockDriver = Driver(
  id: "drv_1001",
  name: "Ramesh Kumar",
  phone: "9876543210",
  licenseNumber: "MH12 2020 0012345",
);

final List<Map<String, dynamic>> rawMockJobs = [
  {
    "_id": "trip_5001",
    "tripId": "TRP-5001",
    "tripStatus": "pending",
    "cargoDetails": {
      "commodity": "Steel Coils",
      "weight": "18 Ton",
      "loadingDate": "2026-06-26"
    },
    "pickupLocations": [
      {
        "city": "Pune",
        "address": "MIDC Bhosari, Pune",
        "lat": 18.6483,
        "lng": 73.8421
      }
    ],
    "dropoffLocations": [
      {
        "city": "Nagpur",
        "address": "Butibori Industrial Area",
        "lat": 21.1060,
        "lng": 79.0539
      }
    ],
    "finalAmount": 45000.0,
    "advancePaid": 15000.0,
    "clientId": {"name": "Speedo Logistics", "phone": "90000 11111"},
  },
  {
    "_id": "trip_5002",
    "tripId": "TRP-5002",
    "tripStatus": "loading",
    "cargoDetails": {
      "commodity": "Cement Bags",
      "weight": "25 Ton",
      "loadingDate": "2026-06-24"
    },
    "pickupLocations": [
      {
        "city": "Mumbai",
        "address": "JNPT, Nhava Sheva",
        "lat": 18.9540,
        "lng": 72.9390
      }
    ],
    "dropoffLocations": [
      {
        "city": "Surat",
        "address": "Sachin GIDC",
        "lat": 21.0635,
        "lng": 72.8729
      }
    ],
    "finalAmount": 38000.0,
    "advancePaid": 20000.0,
    "clientId": {"name": "Gujarat Traders", "phone": "90000 22222"},
  },
  {
    "_id": "trip_5003",
    "tripId": "TRP-5003",
    "tripStatus": "reached",
    "cargoDetails": {
      "commodity": "Electronics",
      "weight": "8 Ton",
      "loadingDate": "2026-06-20"
    },
    "pickupLocations": [
      {
        "city": "Delhi",
        "address": "Okhla Phase 2",
        "lat": 28.5355,
        "lng": 77.3091
      }
    ],
    "dropoffLocations": [
      {
        "city": "Jaipur",
        "address": "Sitapura Industrial Area",
        "lat": 26.7972,
        "lng": 75.8684
      }
    ],
    "finalAmount": 28000.0,
    "advancePaid": 28000.0,
    "clientId": {"name": "Capital Distributors", "phone": "90000 33333"},
  },
  {
    "_id": "trip_5004",
    "tripId": "TRP-5004",
    "tripStatus": "completed",
    "cargoDetails": {
      "commodity": "Textiles",
      "weight": "12 Ton",
      "loadingDate": "2026-06-18"
    },
    "pickupLocations": [
      {
        "city": "Surat",
        "address": "Ring Road, Surat",
        "lat": 21.1702,
        "lng": 72.8311
      }
    ],
    "dropoffLocations": [
      {
        "city": "Ahmedabad",
        "address": "Narol GIDC",
        "lat": 22.9734,
        "lng": 72.6890
      }
    ],
    "finalAmount": 22000.0,
    "advancePaid": 22000.0,
    "clientId": {"name": "Fab India Exports", "phone": "90000 44444"},
  },
];

List<Trip> getMockTrips() {
  return rawMockJobs.map((e) => Trip.fromJson(e)).toList();
}
