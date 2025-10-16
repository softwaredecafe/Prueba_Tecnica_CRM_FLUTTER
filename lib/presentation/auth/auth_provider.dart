import 'package:flutter/material.dart';
import 'package:mini_crm/core/services/auth_service.dart';

class AuthProvider with ChangeNotifier {
  bool _isAuthenticated = false;
  bool _isLoading = true;
  String? _userEmail;

  bool get isAuthenticated => _isAuthenticated;
  bool get isLoading => _isLoading;
  String? get userEmail => _userEmail;

  AuthProvider() {
    _checkAuthStatus();
  }

  Future<void> _checkAuthStatus() async {
    _isLoading = true;
    notifyListeners();

    try {
      _isAuthenticated = await AuthService().isLoggedIn();
      _userEmail = await AuthService().getCurrentUserEmail();
      
      print('Estado de auth recuperado: $_isAuthenticated');
      
    } catch (e) {
      print('Error verificando estado de auth: $e');
      _isAuthenticated = false;
      _userEmail = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<bool> login(String email, String password) async {
    _isLoading = true;
    notifyListeners();

    try {
      final user = await AuthService().login(email, password);
      
      if (user != null) {
        _isAuthenticated = true;
        _userEmail = user.email;
        
        print('Login exitoso para: $email');
        
        notifyListeners();
        return true;
      } else {
        throw Exception('Login falló');
      }

    } catch (e) {
      print('Error en login: $e');
      _isAuthenticated = false;
      _userEmail = null;
      notifyListeners();
      return false;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }

  Future<void> logout() async {
    _isLoading = true;
    notifyListeners();

    try {
      await AuthService().logout();

      _isAuthenticated = false;
      _userEmail = null;
      
      print('Logout exitoso');
      
    } catch (e) {
      print('Error en logout: $e');
      _isAuthenticated = false;
      _userEmail = null;
    } finally {
      _isLoading = false;
      notifyListeners();
    }
  }
}
