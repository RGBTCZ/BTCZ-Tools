import 'dart:convert';
import 'package:shared_preferences/shared_preferences.dart';

class Settings {
  final SharedPreferences prefs;
  Settings(this.prefs);

  static Future<Settings> load() async =>
      Settings(await SharedPreferences.getInstance());

  String getString(String k, [String d = '']) => prefs.getString(k) ?? d;
  Future<void> setString(String k, String v) => prefs.setString(k, v);

  Map<String, dynamic> getJson(String k) {
    final s = prefs.getString(k);
    if (s == null) return {};
    try {
      final d = jsonDecode(s);
      return d is Map ? Map<String, dynamic>.from(d) : {};
    } catch (_) {
      return {};
    }
  }

  Future<void> setJson(String k, Object v) => prefs.setString(k, jsonEncode(v));

  List<dynamic> getList(String k) {
    final s = prefs.getString(k);
    if (s == null) return [];
    try {
      final d = jsonDecode(s);
      return d is List ? d : [];
    } catch (_) {
      return [];
    }
  }
}
