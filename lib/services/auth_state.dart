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

  Future<bool> login(String email, String password) async {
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
    } catch (e) {
      print('[AuthState] login error: $e');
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
    _isLoading = false;
    notifyListeners();
  }

  Future<void> fetchTrips() async {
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
}
