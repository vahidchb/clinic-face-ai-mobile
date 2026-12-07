import 'package:shared_preferences/shared_preferences.dart';

/// Base URL of the clinic backend, kept on the phone.
/// The backend runs on the doctor's PC (run.bat, port 8000). A phone cannot
/// reach the PC's localhost, so this must be the PC's LAN address, e.g.
/// http://192.168.1.5:8000 — and the backend must listen on 0.0.0.0
/// (see README.md: run-lan.bat). The default below is only an example
/// address; the Settings sheet explains how to find the real one.
class Settings {
  static const String _keyBaseUrl = 'base_url';
  static const String defaultBaseUrl = 'http://192.168.1.5:8000';

  static Future<String> loadBaseUrl() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_keyBaseUrl) ?? defaultBaseUrl;
  }

  static Future<void> saveBaseUrl(String url) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString(_keyBaseUrl, url.trim());
  }
}
