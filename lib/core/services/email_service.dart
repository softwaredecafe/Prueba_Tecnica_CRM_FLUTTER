import 'dart:convert';
import 'package:http/http.dart' as http;

class EmailService {
  static final EmailService _instance = EmailService._internal();
  factory EmailService() => _instance;
  EmailService._internal();

  static const String _sendGridApiKey = 'YOUR_SENDGRID_API_KEY';
  static const String _fromEmail = 'noreply@minicrm.com';
  static const String _fromName = 'Mini CRM';

  Future<void> sendPasswordResetEmail({
    required String email,
    required String token,
  }) async {
    try {
      if (_sendGridApiKey == 'YOUR_SENDGRID_API_KEY') {
        await _sendPasswordResetEmailDev(email: email, token: token);
        return;
      }

      final response = await http.post(
        Uri.parse('https://api.sendgrid.com/v3/mail/send'),
        headers: {
          'Authorization': 'Bearer $_sendGridApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'personalizations': [
            {
              'to': [
                {'email': email}
              ],
              'dynamic_template_data': {
                'reset_token': token,
                'reset_url': 'https://yourapp.com/reset-password?token=$token',
              }
            }
          ],
          'from': {
            'email': _fromEmail,
            'name': _fromName,
          },
          'template_id': 'd-your-template-id-here',
          'subject': 'Restablecer tu contraseña - Mini CRM',
          'content': [
            {
              'type': 'text/plain',
              'value': 'Tu token de recuperación es: $token\n\n'
                       'Ingresa este token en la app para restablecer tu contraseña.\n\n'
                       'Este token expira en 24 horas.'
            }
          ]
        }),
      );

      if (response.statusCode != 202) {
        throw Exception('Error enviando email: ${response.statusCode}');
      }

      print('✅ Email de recuperación enviado a: $email');
    } catch (e) {
      print('❌ Error enviando email real: $e');
      await _sendPasswordResetEmailDev(email: email, token: token);
    }
  }

  Future<void> _sendPasswordResetEmailDev({
    required String email,
    required String token,
  }) async {
    await Future.delayed(Duration(seconds: 2));
    print('📧 [MODO DESARROLLO] Email de recuperación enviado a: $email');
    print('🔑 [MODO DESARROLLO] Token de recuperación: $token');
    print('⏰ [MODO DESARROLLO] Este token expira en 24 horas');
    print('🌐 [MODO DESARROLLO] URL simulada: https://minicrm.com/reset-password?token=$token&email=$email');
  }

  Future<void> sendWelcomeEmail(String email, String name) async {
    try {
      if (_sendGridApiKey == 'YOUR_SENDGRID_API_KEY') {
        print('👋 [MODO DESARROLLO] Email de bienvenida para: $name <$email>');
        return;
      }

      final response = await http.post(
        Uri.parse('https://api.sendgrid.com/v3/mail/send'),
        headers: {
          'Authorization': 'Bearer $_sendGridApiKey',
          'Content-Type': 'application/json',
        },
        body: jsonEncode({
          'personalizations': [
            {
              'to': [
                {'email': email}
              ],
              'dynamic_template_data': {'name': name}
            }
          ],
          'from': {
            'email': _fromEmail,
            'name': _fromName,
          },
          'template_id': 'd-your-welcome-template-id',
          'subject': '¡Bienvenido a Mini CRM!',
          'content': [
            {
              'type': 'text/plain',
              'value': 'Hola $name,\n\n¡Bienvenido a Mini CRM! Tu cuenta ha sido creada exitosamente.\n\n'
                       'Comienza a gestionar tus contactos y oportunidades ahora mismo.\n\n'
                       'Saludos,\nEquipo Mini CRM'
            }
          ]
        }),
      );

      if (response.statusCode != 202) {
        throw Exception('Error enviando email de bienvenida: ${response.statusCode}');
      }

      print('✅ Email de bienvenida enviado a: $email');
    } catch (e) {
      print('❌ Error enviando email de bienvenida: $e');
      print('👋 [FALLBACK] Email de bienvenida simulado para: $name <$email>');
    }
  }
}
