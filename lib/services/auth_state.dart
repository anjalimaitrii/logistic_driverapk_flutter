import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:geolocator/geolocator.dart';
import 'package:logistic_driverapk_flutter/models/driver.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/api_service.dart';
import 'package:logistic_driverapk_flutter/services/location_service.dart';

class AuthState extends ChangeNotifier {
  Driver? _driver;
  List<Trip> _trips = [];
  bool _isLoading = false;
  // True only for the Play Store review demo session, so its sample trip and
  // status changes stay entirely local (no backend, no real data).
  bool _isDemo = false;

  Driver? get driver => _driver;
  List<Trip> get trips => _trips;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _driver != null;

  Trip? get activeTrip {
    for (final t in _trips) {
      final status = t.tripStatus.toLowerCase();
      if (status != 'completed' && status != 'delivered') return t;
    }
    // Every trip is finished → no active job (home shows the empty state
    // instead of resurrecting a completed trip back at "Trip Start").
    return null;
  }

  Future<void> checkSavedAuth() async {
    _isLoading = true;
    notifyListeners();

    try {
      final token = await ApiService.instance.getToken();
      if (token != null) {
        final res = await ApiService.instance.get('/driver-app/me');
        if (res.statusCode == 200) {
          final data = jsonDecode(res.body);
          _driver = Driver.fromJson(data);
          await fetchTrips();
        } else {
          await ApiService.instance.clearToken();
        }
      }
    } catch (e) {
      print('[AuthState] checkSavedAuth error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  // Play Store review demo login: signs in a synthetic driver with no backend
  // record, so review access never depends on (or pollutes) real driver data.
  // The app opens with an empty job list.
  static const String _demoEmail = 'anjali.jangid@maitriiinfotech.com';
  static const String _demoPassword = 'Fleet@123';

  /// Why the last login attempt failed, for the login screen to display.
  /// Null while unset / after a successful login.
  String? loginError;

  Future<bool> login(String email, String password) async {
    loginError = null;
    if (email.trim().toLowerCase() == _demoEmail && password == _demoPassword) {
      await ApiService.instance.clearToken();
      _isDemo = true;
      _driver = Driver(
        id: 'demo',
        name: 'Demo Driver',
        phone: '9999999999',
        licenseNumber: 'DEMO',
      );
      _trips = [_buildDemoTrip()];
      _isLoading = false;
      notifyListeners();
      return true;
    }

    _isDemo = false;
    _isLoading = true;
    notifyListeners();

    try {
      final res = await ApiService.instance.post('/driver-app/login', {
        'email': email,
        'password': password,
      });

      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        final token = data['token'];
        await ApiService.instance.saveToken(token);
        _driver = Driver.fromJson(data['driver']);
        await fetchTrips();
        _isLoading = false;
        notifyListeners();
        return true;
      }

      // Surface the backend's reason (e.g. "Driver not found",
      // "Invalid credentials") instead of a generic message.
      try {
        final data = jsonDecode(res.body);
        loginError = (data['message'] as String?)?.trim();
      } catch (_) {}
      loginError ??= 'Login failed. Please try again.';
    } catch (e) {
      print('[AuthState] login error: $e');
      loginError = 'Could not connect to the server. Check your internet connection and try again.';
    }

    _isLoading = false;
    notifyListeners();
    return false;
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();
    try {
      await ApiService.instance.clearToken();
    } catch (_) {}
    _driver = null;
    _trips = [];
    _isDemo = false;
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchTrips() async {
    if (_isDemo) return; // keep the local sample trip
    try {
      final res = await ApiService.instance.get('/driver-app/trips');
      if (res.statusCode == 200) {
        final Map<String, dynamic> data = jsonDecode(res.body);
        final List<dynamic> list = data['data'] ?? [];
        _trips = list.map((item) {
          final bookingJson = item['booking'] as Map<String, dynamic>;
          return Trip.fromJson(bookingJson);
        }).toList();
        notifyListeners();
      }
    } catch (e) {
      print('[AuthState] fetchTrips error: $e');
    }
  }

  Future<bool> updateTripStatus(
    String bookingId,
    String newStatus, {
    Map<String, dynamic>? extra,
  }) async {
    // Demo session: advance the sample trip locally, no backend involved.
    if (_isDemo) {
      final idx = _trips.indexWhere((t) => t.id == bookingId);
      if (idx != -1) {
        _trips[idx].tripStatus = newStatus.toLowerCase();
        notifyListeners();
      }
      return true;
    }

    try {
      Position? position;
      if (newStatus == 'started' || newStatus == 'completed') {
        position = await LocationService.getCurrentLocation();
      }

      final Map<String, dynamic> body = {
        'tripStatus': newStatus,
        if (extra != null) ...extra,
      };

      if (newStatus == 'started' && position != null) {
        body['tripStartCoords'] = {
          'lat': position.latitude,
          'lng': position.longitude,
        };
      } else if (newStatus == 'completed' && position != null) {
        body['tripEndCoords'] = {
          'lat': position.latitude,
          'lng': position.longitude,
        };
      }

      final res = await ApiService.instance.patch(
        '/driver-app/trips/$bookingId/status',
        body,
      );

      if (res.statusCode == 200) {
        await fetchTrips();
        return true;
      }
    } catch (e) {
      print('[AuthState] updateTripStatus error: $e');
    }
    return false;
  }

  // Sample trip shown only in the Play Store review demo session, so the
  // reviewer can explore the full trip flow (details, addresses, status
  // controls) without any real booking.
  Trip _buildDemoTrip() {
    return Trip(
      id: 'demo-trip-1',
      tripId: 'DEMO-001',
      tripStatus: 'started',
      cargoDetails: CargoDetails(
        commodity: 'Bottled Water',
        weight: '1200',
        loadingDate: '2026-01-15',
      ),
      pickupLocations: const [
        Location(
          city: 'Lusaka',
          plotNo: 'Plot 12',
          street: 'Great East Road',
          state: 'Lusaka Province',
          country: 'Zambia',
          contactPerson: 'James Banda',
          contactNumber: '+260 97 000 0001',
          lat: -15.3875,
          lng: 28.3228,
        ),
        Location(
          city: 'Kabwe',
          plotNo: 'Plot 8',
          street: 'Freedom Way',
          state: 'Central Province',
          country: 'Zambia',
          contactPerson: 'Mary Phiri',
          contactNumber: '+260 97 000 0002',
          lat: -14.4469,
          lng: 28.4464,
        ),
      ],
      dropoffLocations: const [
        Location(
          city: 'Ndola',
          plotNo: 'Plot 45',
          street: 'President Avenue',
          state: 'Copperbelt Province',
          country: 'Zambia',
          contactPerson: 'Peter Zulu',
          contactNumber: '+260 97 000 0003',
          lat: -12.9587,
          lng: 28.6366,
        ),
      ],
      finalAmount: 5000,
      advancePaid: 2000,
      client: ClientInfo(name: 'Demo Client Ltd', phone: '+260 97 111 1111'),
    );
  }
}
