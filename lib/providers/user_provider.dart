import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../services/local_storage.dart';

class UserProvider with ChangeNotifier {
  User? _user;
  bool _isLoading = true;

  User? get user => _user;
  bool get isLoading => _isLoading;

  Future<void> loadUser() async {
    final data = await LocalStorage.getUser();
    if (data['id'] != null) {
      _user = User(
        id: data['id']!,
        name: data['name']!,
        role: data['role']!,
        email: data['email'] ?? '',
      );
    }
    _isLoading = false;
    notifyListeners();
  }

  void setUser(User user) {
    _user = user;
    LocalStorage.saveUser(user.id, user.name, user.role, user.email);
    notifyListeners();
  }

  void logout() {
    _user = null;
    LocalStorage.clearUser();
    notifyListeners();
  }
}
