import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:shared_preferences/shared_preferences.dart';

/// Client-side settings — the backend base URL, persisted between runs.
class AppSettings extends ChangeNotifier {
  AppSettings._(this._prefs) : baseUrl = _prefs.getString(_baseUrlKey) ?? defaultBaseUrl;

  static const String _baseUrlKey = 'dentaldesk.server.url';
  static const String defaultBaseUrl = 'http://localhost:8082';

  final SharedPreferences _prefs;
  String baseUrl;

  static Future<AppSettings> load() async {
    final prefs = await SharedPreferences.getInstance();
    return AppSettings._(prefs);
  }

  Future<void> setBaseUrl(String value) async {
    var normalized = value.trim();
    if (normalized.endsWith('/')) {
      normalized = normalized.substring(0, normalized.length - 1);
    }
    baseUrl = normalized;
    await _prefs.setString(_baseUrlKey, normalized);
    notifyListeners();
  }
}
