import 'dart:convert';
import 'dart:io';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import 'package:image_picker/image_picker.dart';
import 'package:shared_preferences/shared_preferences.dart';

class ApiService {
  static final ApiService instance = ApiService._internal();
  ApiService._internal();

  // Deployed backend (AWS). Release builds — including the Play Store APK —
  // always hit this. No IP/tunnel involved in production.
  static const String _prodUrl = 'https://fleet-backend-dev.maitriiinfotech.com/api';

  String get baseUrl {
    // 1. Release build → always the deployed backend.
    if (kReleaseMode) return _prodUrl;

    // 2. Explicit override, e.g. to test prod from a debug build:
    //    flutter run --dart-define=API_URL=https://.../api
    const override = String.fromEnvironment('API_URL');
    if (override.isNotEmpty) return override;

    // 3. Debug/dev fallback → local backend on the dev PC.
    if (kIsWeb) return 'http://localhost:5000/api';
    try {
      if (Platform.isAndroid) {
        // Physical device reaches the PC backend over USB. Run once per
        // USB connection:  adb reverse tcp:5000 tcp:5000
        // That tunnels the phone's localhost:5000 to the PC's backend, so
        // there is no LAN IP to update when the wifi/router changes it.
        return 'http://localhost:5000/api';
      }
    } catch (_) {}
    return 'http://localhost:5000/api';
  }

  Future<Map<String, String>> _headers() async {
    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('driverToken');
    return {
      'Content-Type': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };
  }

  Future<http.Response> get(String path) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _headers();
    return await http.get(url, headers: headers);
  }

  Future<http.Response> post(String path, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _headers();
    return await http.post(url, headers: headers, body: jsonEncode(body));
  }

  Future<http.Response> patch(String path, Map<String, dynamic> body) async {
    final url = Uri.parse('$baseUrl$path');
    final headers = await _headers();
    return await http.patch(url, headers: headers, body: jsonEncode(body));
  }

  Future<List<String>> uploadFiles(List<XFile> files, {String folder = 'job-attachments'}) async {
    if (files.isEmpty) return [];

    final url = Uri.parse('$baseUrl/upload');
    final request = http.MultipartRequest('POST', url);

    final prefs = await SharedPreferences.getInstance();
    final token = prefs.getString('driverToken');
    if (token != null) {
      request.headers['Authorization'] = 'Bearer $token';
    }

    request.fields['folder'] = folder;

    for (var file in files) {
      final bytes = await file.readAsBytes();
      final multipartFile = http.MultipartFile.fromBytes(
        'files',
        bytes,
        filename: file.name,
      );
      request.files.add(multipartFile);
    }

    final response = await request.send();
    final responseBody = await response.stream.bytesToString();

    if (response.statusCode == 200) {
      final data = jsonDecode(responseBody);
      if (data['success'] == true && data['files'] != null) {
        final list = data['files'] as List;
        return list.map((f) => f['url'] as String).toList();
      }
    }

    throw Exception('Failed to upload files: $responseBody');
  }

  Future<void> saveToken(String token) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('driverToken', token);
  }

  Future<void> clearToken() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove('driverToken');
  }

  Future<String?> getToken() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString('driverToken');
  }
}
