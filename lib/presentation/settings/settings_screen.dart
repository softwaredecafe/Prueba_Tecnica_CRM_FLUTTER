import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../shared/providers/theme_provider.dart';
import '../shared/providers/language_provider.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({Key? key}) : super(key: key);

  @override
  Widget build(BuildContext context) {
    final languageProvider = Provider.of<LanguageProvider>(context);
    
    return Scaffold(
      appBar: AppBar(
        title: Text(languageProvider.getText('Configuración', 'Settings')),
      ),
      body: Padding(
        padding: const EdgeInsets.all(16.0),
        child: Column(
          children: [
            // TEMA
            Consumer<ThemeProvider>(
              builder: (context, themeProvider, child) {
                return Card(
                  child: ListTile(
                    leading: Icon(themeProvider.themeMode == ThemeMode.dark 
                        ? Icons.dark_mode 
                        : Icons.light_mode),
                    title: Text(languageProvider.getText('Tema Oscuro', 'Dark Theme')),
                    subtitle: Text(themeProvider.themeMode == ThemeMode.dark 
                        ? languageProvider.getText('Activado', 'Enabled') 
                        : languageProvider.getText('Desactivado', 'Disabled')),
                    trailing: Switch(
                      value: themeProvider.themeMode == ThemeMode.dark,
                      onChanged: (value) {
                        themeProvider.toggleTheme();
                      },
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 16),
            
            // IDIOMA
            Consumer<LanguageProvider>(
              builder: (context, languageProvider, child) {
                return Card(
                  child: ListTile(
                    leading: Icon(Icons.language),
                    title: Text(languageProvider.getText('Idioma', 'Language')),
                    subtitle: Text(languageProvider.currentLanguage == 'es' 
                        ? 'Español' 
                        : 'English'),
                    trailing: Switch(
                      value: languageProvider.currentLanguage == 'en',
                      onChanged: (value) {
                        languageProvider.toggleLanguage();
                      },
                    ),
                  ),
                );
              },
            ),
            SizedBox(height: 16),
            
            // INFORMACIÓN
            Card(
              child: ListTile(
                leading: Icon(Icons.info),
                title: Text(languageProvider.getText('Acerca de', 'About')),
                subtitle: Text('Mini CRM v1.0.0'),
                onTap: () {
                  _showAboutDialog(context, languageProvider);
                },
              ),
            ),
          ],
        ),
      ),
    );
  }

  void _showAboutDialog(BuildContext context, LanguageProvider languageProvider) {
    showDialog(
      context: context,
      builder: (context) => AlertDialog(
        title: Text('Mini CRM'),
        content: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(languageProvider.getText('Versión', 'Version') + ': 1.0.0'),
            SizedBox(height: 8),
            Text(languageProvider.getText('Sistema de gestión de relaciones con clientes', 'Customer Relationship Management System')),
            SizedBox(height: 8),
            Text(languageProvider.getText('Desarrollado con Flutter', 'Developed with Flutter')),
          ],
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context),
            child: Text(languageProvider.getText('Cerrar', 'Close')),
          ),
        ],
      ),
    );
  }
}