import 'package:shared_preferences/shared_preferences.dart';

class LocalStorage {
  static Future<void> saveUser(
    String id,
    String name,
    String role,
    String email,
  ) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('userId', id);
    await prefs.setString('userName', name);
    await prefs.setString('userRole', role);
    await prefs.setString('userEmail', email);
  }

  static Future<Map<String, String?>> getUser() async {
    final prefs = await SharedPreferences.getInstance();
    return {
      'id': prefs.getString('userId'),
      'name': prefs.getString('userName'),
      'role': prefs.getString('userRole'),
      'email': prefs.getString('userEmail'),
    };
  }

  static Future<void> clearUser() async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.clear();
  }
}
