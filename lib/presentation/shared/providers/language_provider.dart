import 'package:flutter/material.dart';
import 'package:shared_preferences/shared_preferences.dart';

class LanguageProvider with ChangeNotifier {
  String _currentLanguage = 'es';

  String get currentLanguage => _currentLanguage;

  LanguageProvider() {
    _loadLanguage();
  }

  Future<void> _loadLanguage() async {
    final prefs = await SharedPreferences.getInstance();
    _currentLanguage = prefs.getString('language') ?? 'es';
    notifyListeners();
  }

  Future<void> toggleLanguage() async {
    _currentLanguage = _currentLanguage == 'es' ? 'en' : 'es';
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.setString('language', _currentLanguage);
    
    notifyListeners();
  }

  // Método para obtener textos según el idioma
  String getText(String esText, String enText) {
    return _currentLanguage == 'es' ? esText : enText;
  }

  // Métodos para textos comunes
  String get appTitle => getText('Mini CRM', 'Mini CRM');
  String get contacts => getText('Contactos', 'Contacts');
  String get opportunities => getText('Oportunidades', 'Opportunities');
  String get activities => getText('Actividades', 'Activities');
  String get settings => getText('Configuración', 'Settings');
  String get darkTheme => getText('Tema Oscuro', 'Dark Theme');
  String get language => getText('Idioma', 'Language');
}
