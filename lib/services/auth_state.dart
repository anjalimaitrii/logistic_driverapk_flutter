import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:logistic_driverapk_flutter/models/driver.dart';
import 'package:logistic_driverapk_flutter/models/trip.dart';
import 'package:logistic_driverapk_flutter/services/api_service.dart';
import 'package:logistic_driverapk_flutter/services/location_service.dart';

class AuthState extends ChangeNotifier {
  Driver? _driver;
  List<Trip> _trips = [];
  bool _isLoading = false;

  // True only for the Play Store review demo session: its sample trip and
  // status changes stay entirely on the phone (no backend, no real data).
  bool _isDemo = false;

  // The fleet team moves trips from the web panel at any time (return,
  // repositioning, completion, a new job). Poll so the driver sees it.
  static const Duration _refreshInterval = Duration(seconds: 30);
  Timer? _refreshTimer;

  // The last attempt to reach the server failed (no signal, timeout, server
  // error). The driver stays signed in; the screen says so instead of
  // pretending there is no job.
  bool _serverUnreachable = false;
  bool _tripsLoaded = false;
  // A token is saved but the server could not confirm it and there is no saved
  // profile to open with: show "can't reach the server" with a retry.
  bool _startupFailed = false;
  Future<void>? _tripsInFlight;

  // The driver's next job: sent once the current trip's cargo is off and the
  // accountant has approved it. The driver starts it from the app.
  Trip? _nextJob;

  Driver? get driver => _driver;
  List<Trip> get trips => _trips;
  Trip? get nextJob => _nextJob;
  bool get isLoading => _isLoading;
  bool get isAuthenticated => _driver != null;
  bool get serverUnreachable => _serverUnreachable;

  /// The driver must set their own password before using the app.
  bool get mustChangePassword => !_isDemo && (_driver?.mustChangePassword ?? false);

  // The password typed at this session's login, held in memory only, so the
  // first-login screen does not ask for it again. Gone on logout or restart.
  String? _sessionPassword;
  bool get knowsCurrentPassword => _sessionPassword != null;
  bool get tripsLoaded => _tripsLoaded;
  bool get startupFailed => _startupFailed;

  /// Why the last login attempt failed, or why the session ended, for the login
  /// screen. Null after success.
  String? loginError;

  static const String _sessionEnded = 'Your session has ended. Please log in again.';

  /// The driver's current job. The backend sends only active, approved jobs.
  Trip? get activeTrip {
    for (final t in _trips) {
      if (t.tripStatus.trim().toLowerCase() != 'completed') return t;
    }
    return null;
  }

  void _startAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = Timer.periodic(_refreshInterval, (_) {
      if (_driver != null && !_isDemo) fetchTrips();
    });
  }

  void _stopAutoRefresh() {
    _refreshTimer?.cancel();
    _refreshTimer = null;
  }

  @override
  void dispose() {
    _stopAutoRefresh();
    super.dispose();
  }

  /// Opens the saved session. Only the server saying the login is no longer
  /// valid (401/403/404) signs the driver out. No signal, a timeout or a server
  /// error during a deploy keeps them signed in: they open on the job screen
  /// from the saved profile, or on a "can't reach the server" screen.
  Future<void> checkSavedAuth() async {
    _isLoading = true;
    _startupFailed = false;
    notifyListeners();
    try {
      final token = await ApiService.instance.getToken();
      if (token != null) {
        http.Response? res;
        try {
          res = await ApiService.instance.get('/driver-app/me');
        } catch (e) {
          debugPrint('[AuthState] /me unreachable: $e');
        }

        if (res != null && res.statusCode == 200) {
          final profile = Map<String, dynamic>.from(jsonDecode(res.body) as Map);
          _driver = Driver.fromJson(profile);
          await ApiService.instance.saveProfile(profile);
        } else if (res != null && const [401, 403, 404].contains(res.statusCode)) {
          await ApiService.instance.clearToken();
          loginError = serverMessage(res.body, _sessionEnded);
        } else {
          _serverUnreachable = true;
          final saved = await ApiService.instance.getProfile();
          if (saved != null) {
            _driver = Driver.fromJson(saved);
          } else {
            _startupFailed = true;
          }
        }

        if (_driver != null) {
          await fetchTrips();
          _startAutoRefresh();
        }
      }
    } catch (e) {
      debugPrint('[AuthState] checkSavedAuth error: $e');
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  /// The server turned the login away (expired, account removed or suspended):
  /// back to the login screen with its reason.
  Future<void> _endSession(String body) async {
    final reason = serverMessage(body, _sessionEnded);
    await logout();
    loginError = reason;
    notifyListeners();
  }

  // Play Store review login: a local-only session with a sample trip. Not a real
  // person's account and not the drivers' shared password. Play Console → App
  // access must list these.
  static const String _demoEmail = 'review.driver@speedogistic.demo';
  static const String _demoPassword = 'PlayReview#2026';

  Future<bool> login(String email, String password) async {
    loginError = null;
    if (email.trim().toLowerCase() == _demoEmail && password == _demoPassword) {
      await ApiService.instance.clearToken();
      _isDemo = true;
      _driver = Driver(id: 'demo', name: 'Demo Driver', phone: '9999999999');
      _trips = [_buildDemoTrip()];
      notifyListeners();
      return true;
    }

    // The login screen shows its own spinner. Raising [isLoading] here would
    // swap it for the startup spinner and throw away the typed email and error.
    _isDemo = false;

    try {
      final res = await ApiService.instance.post('/driver-app/login', {
        'email': email.trim(),
        'password': password,
      });
      if (res.statusCode == 200) {
        final data = jsonDecode(res.body);
        await ApiService.instance.saveToken(data['token']);
        final profile = Map<String, dynamic>.from(data['driver'] as Map);
        _driver = Driver.fromJson(profile);
        _sessionPassword = password;
        await ApiService.instance.saveProfile(profile);
        await fetchTrips();
        _startAutoRefresh();
        notifyListeners();
        return true;
      }
      // The backend's reason, e.g. "Invalid email or password." or a lock-out.
      loginError = serverMessage(res.body, 'Login failed. Please try again.');
    } catch (e) {
      debugPrint('[AuthState] login error: $e');
      loginError = 'Could not connect to the server. Check your internet connection and try again.';
    }
    return false;
  }

  Future<void> logout() async {
    _stopAutoRefresh();
    try {
      await ApiService.instance.clearToken();
    } catch (_) {}
    _driver = null;
    _trips = [];
    _nextJob = null;
    _isDemo = false;
    _sessionPassword = null;
    _tripsLoaded = false;
    _serverUnreachable = false;
    _startupFailed = false;
    notifyListeners();
  }

  /// Sets the driver's own password. [current] may be left out right after
  /// login (the password just typed is used). Returns null on success, else the
  /// reason to show.
  Future<String?> changePassword({String? current, required String newPassword}) async {
    final currentPassword = current ?? _sessionPassword;
    if (currentPassword == null || currentPassword.isEmpty) return 'Enter your current password.';
    try {
      final res = await ApiService.instance.post('/driver-app/password', {
        'currentPassword': currentPassword,
        'newPassword': newPassword,
      });
      if (res.statusCode == 200) {
        final d = _driver!;
        _driver = Driver(id: d.id, name: d.name, phone: d.phone);
        _sessionPassword = null;
        await ApiService.instance.saveProfile({'_id': d.id, 'name': d.name, 'phone': d.phone});
        notifyListeners();
        return null;
      }
      if (res.statusCode == 401) {
        await _endSession(res.body);
        return loginError;
      }
      return serverMessage(res.body, 'Could not change the password (${res.statusCode}).');
    } catch (e) {
      debugPrint('[AuthState] change password error: $e');
      return 'Could not reach the server. Check your connection and try again.';
    }
  }

  /// Reloads the driver's jobs. A refresh already on its way is shared, so a
  /// slow network does not pile up a new request every 30 seconds.
  Future<void> fetchTrips() {
    if (_isDemo) return Future.value(); // keep the local sample trip
    return _tripsInFlight ??= _loadTrips().whenComplete(() => _tripsInFlight = null);
  }

  Future<void> _loadTrips() async {
    try {
      final res = await ApiService.instance.get('/driver-app/trips');
      if (res.statusCode == 200) {
        final body = jsonDecode(res.body) as Map<String, dynamic>;
        Trip tripOf(dynamic item) => Trip.fromJson(
              item['booking'] as Map<String, dynamic>,
              truckNumber: (item['assignment']?['truckNumber'] ?? '').toString(),
            );
        _trips = ((body['data'] as List?) ?? []).map(tripOf).toList();
        final next = body['nextJob'];
        _nextJob = next is Map && next['booking'] is Map ? tripOf(next) : null;
        _tripsLoaded = true;
        _serverUnreachable = false;
        notifyListeners();
        return;
      }
      if (res.statusCode == 401) {
        await _endSession(res.body);
        return;
      }
      _serverUnreachable = true;
      notifyListeners();
    } catch (e) {
      debugPrint('[AuthState] fetchTrips error: $e');
      _serverUnreachable = true;
      notifyListeners();
    }
  }

  /// Sets the trip to [statusId]. Returns null on success, else the reason to
  /// show. Trip Start also sends the phone's position (the server prefers the
  /// truck's live GPS and falls back to this).
  Future<String?> updateTripStatus(String bookingId, String statusId) async {
    if (_isDemo) return _setDemoStatus(bookingId, statusId);

    final body = <String, dynamic>{'tripStatus': statusId};
    if (statusId == 'started') {
      final position = await LocationService.getCurrentLocation();
      if (position != null) {
        body['tripStartCoords'] = {'lat': position.latitude, 'lng': position.longitude};
      }
    }
    return _patchStatus(bookingId, body);
  }

  /// The offloading receipt at the last drop — same payload as the web panel's
  /// "Cargo Offloading Receipt". Files are uploaded first; if that fails the
  /// trip is not touched. Returns null on success, else the reason to show.
  Future<String?> submitOffloading(
    String bookingId,
    String statusId, {
    required List<String> deliveryOrders,
    required List<Map<String, dynamic>> damages,
    required List<XFile> files,
  }) async {
    if (_isDemo) return _setDemoStatus(bookingId, statusId);

    final List<Map<String, dynamic>> attachments;
    try {
      attachments = await ApiService.instance.uploadFiles(files);
    } catch (e) {
      debugPrint('[AuthState] upload error: $e');
      final reason = e.toString().replaceFirst('Exception: ', '');
      return 'Could not upload the files: $reason Check your connection and try again.';
    }

    return _patchStatus(bookingId, {
      'tripStatus': statusId,
      'deliveryOrders': deliveryOrders,
      'damages': damages,
      'attachments': attachments,
    });
  }

  Future<String?> _patchStatus(String bookingId, Map<String, dynamic> body) async {
    try {
      final res = await ApiService.instance.patch('/driver-app/trips/$bookingId/status', body);
      if (res.statusCode == 200) {
        await fetchTrips();
        return null;
      }
      if (res.statusCode == 401) {
        await _endSession(res.body);
        return loginError;
      }
      // The fleet team may have moved this trip on the web since the last
      // refresh: show their current state along with the server's reason.
      await fetchTrips();
      return serverMessage(res.body, 'Could not update the trip (${res.statusCode}).');
    } catch (e) {
      debugPrint('[AuthState] status update error: $e');
      return 'Could not reach the server. Check your connection and try again.';
    }
  }

  String? _setDemoStatus(String bookingId, String statusId) {
    final idx = _trips.indexWhere((t) => t.id == bookingId);
    if (idx != -1) {
      _trips[idx].tripStatus = statusId;
      notifyListeners();
    }
    return null;
  }

  // Sample trip for the Play Store review session, so the reviewer can walk the
  // whole flow without any real booking.
  Trip _buildDemoTrip() {
    return Trip(
      id: 'demo-trip-1',
      tripId: 'DEMO-001',
      tripStatus: '',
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
        ),
        Location(
          city: 'Kabwe',
          plotNo: 'Plot 8',
          street: 'Freedom Way',
          state: 'Central Province',
          country: 'Zambia',
          contactPerson: 'Mary Phiri',
          contactNumber: '+260 97 000 0002',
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
        ),
      ],
      client: ClientInfo(name: 'Demo Client Ltd', phone: '+260 97 111 1111'),
    );
  }
}
