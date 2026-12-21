import 'dart:async';
import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:http_parser/http_parser.dart';
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// How long a request may take before the app gives up and says so. Trucks lose
/// signal often; without a limit a stalled request spins forever and the
/// driver cannot retry.
const Duration requestTimeout = Duration(seconds: 20);

/// Photos are bigger: one upload batch gets longer.
const Duration uploadTimeout = Duration(seconds: 90);

/// The upload API (`POST /api/upload`) takes at most this many files per request.
const int maxFilesPerUpload = 10;

/// Content type for an upload, from its file name. The web POD viewer previews
/// a file only when its stored type starts with `image/`.
String contentTypeFor(String fileName) {
  final dot = fileName.lastIndexOf('.');
  final ext = dot == -1 ? '' : fileName.substring(dot + 1).toLowerCase();
  switch (ext) {
    case 'jpg':
    case 'jpeg':
      return 'image/jpeg';
    case 'png':
      return 'image/png';
    case 'webp':
      return 'image/webp';
    default:
      return 'application/octet-stream';
  }
}

/// [items] split into lists of at most [size].
List<List<T>> chunk<T>(List<T> items, int size) => [
      for (var i = 0; i < items.length; i += size)
        items.sublist(i, i + size > items.length ? items.length : i + size),
    ];

/// The backend's reason (`message`, or `error` from the upload API), else [fallback].
String serverMessage(String body, String fallback) {
  try {
    final data = jsonDecode(body);
    if (data is Map) {
      final text = (data['message'] ?? data['error'] ?? '').toString().trim();
      if (text.isNotEmpty) return text;
    }
  } catch (_) {}
  return fallback;
}

class ApiService {
  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  // Deployed backend. Release builds — including the Play Store app — always hit this.
  static const String _prodUrl = 'https://fleet-main-backend.maitriiinfotech.com/api';

  String get baseUrl {
    if (kReleaseMode) return _prodUrl;
    // Explicit override, e.g. to test prod from a debug build:
    //   flutter run --dart-define=API_URL=https://.../api
    const override = String.fromEnvironment('API_URL');
    if (override.isNotEmpty) return override;
    // Local backend. A physical phone reaches the PC over USB after:
    //   adb reverse tcp:5000 tcp:5000
    return 'http://localhost:5000/api';
  }

  Future<Map<String, String>> _headers() async {
    final token = await getToken();
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> get(String path) async =>
      http.get(Uri.parse('$baseUrl$path'), headers: await _headers()).timeout(requestTimeout);

  Future<http.Response> post(String path, Map<String, dynamic> body) async =>
      http.post(Uri.parse('$baseUrl$path'), headers: await _headers(), body: jsonEncode(body)).timeout(requestTimeout);

  Future<http.Response> patch(String path, Map<String, dynamic> body) async =>
      http.patch(Uri.parse('$baseUrl$path'), headers: await _headers(), body: jsonEncode(body)).timeout(requestTimeout);

  /// Uploads [files] (in batches the API accepts) and returns them as
  /// `{name, url, size, type}` maps — the shape a booking's `attachments` stores,
  /// the same the web panel sends. Throws with the server's reason on failure.
  Future<List<Map<String, dynamic>>> uploadFiles(List<XFile> files, {String folder = 'job-attachments'}) async {
    final token = await getToken();
    final uploaded = <Map<String, dynamic>>[];

    for (final batch in chunk(files, maxFilesPerUpload)) {
      final request = http.MultipartRequest('POST', Uri.parse('$baseUrl/upload'));
      if (token != null) request.headers['Authorization'] = 'Bearer $token';
      request.fields['folder'] = folder;
      for (final file in batch) {
        request.files.add(http.MultipartFile.fromBytes(
          'files',
          await file.readAsBytes(),
          filename: file.name,
          contentType: MediaType.parse(contentTypeFor(file.name)),
        ));
      }

      final response = await request.send().timeout(uploadTimeout);
      final body = await response.stream.bytesToString().timeout(uploadTimeout);
      final data = response.statusCode == 200 ? _tryDecode(body) : null;
      if (data is! Map || data['success'] != true || data['files'] is! List) {
        throw Exception(serverMessage(body, 'Upload failed (${response.statusCode}).'));
      }
      uploaded.addAll((data['files'] as List).map((f) => Map<String, dynamic>.from(f as Map)));
    }
    return uploaded;
  }

  static Object? _tryDecode(String body) {
    try {
      return jsonDecode(body);
    } catch (_) {
      return null;
    }
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('driverToken', token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('driverToken');
    await prefs.remove('driverProfile');
  }

  /// The signed-in driver's name and phone, kept so the app can open on the
  /// job screen when the server cannot be reached at start-up.
  Future<void> saveProfile(Map<String, dynamic> profile) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('driverProfile', jsonEncode({
      '_id': profile['_id'] ?? profile['id'],
      'name': profile['name'],
      'phone': profile['phone'],
      'mustChangePassword': profile['mustChangePassword'] == true,
    }));
  }

  Future<Map<String, dynamic>?> getProfile() async {
    final prefs = await SharedPreferences.getInstance();
    final raw = prefs.getString('driverProfile');
    final data = raw == null ? null : _tryDecode(raw);
    return data is Map ? Map<String, dynamic>.from(data) : null;
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('driverToken');
  }
}
