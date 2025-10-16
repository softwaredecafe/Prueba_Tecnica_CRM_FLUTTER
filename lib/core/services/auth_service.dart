import 'package:google_sign_in/google_sign_in.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:mini_crm/data/models/user.dart';
import 'package:mini_crm/core/services/database_service_unified.dart';
import 'package:mini_crm/core/services/email_service.dart';
import 'package:mini_crm/core/models/password_reset_token.dart';
import 'package:mini_crm/core/utils/password_hasher.dart';

class AuthService {
  static final AuthService _instance = AuthService._internal();
  factory AuthService() => _instance;
  AuthService._internal();

  final GoogleSignIn _googleSignIn = GoogleSignIn(
    scopes: [
      'email',
      'profile',
    ],
  );

  static const String _authKey = 'user_session';
  static const String _userIdKey = 'user_id';
  static const String _userEmailKey = 'user_email';

  // ========== REGISTER CON HASH ==========
  Future<User?> register({
    required String name,
    required String email,
    required String password,
    required String phone,
    String? avatar,
  }) async {
    // Validaciones
    if (!_isValidEmail(email)) {
      throw Exception('Formato de email inválido');
    }
    if (password.length < 6) {
      throw Exception('La contraseña debe tener al menos 6 caracteres');
    }
    if (!_isValidPhone(phone)) {
      throw Exception('Formato de teléfono inválido');
    }

    // Verificar si el usuario ya existe
    final existingUser = await DatabaseService().getUserByEmail(email);
    if (existingUser != null) {
      throw Exception('El email ya está registrado');
    }

    // Generar hash de contraseña
    final passwordData = PasswordHasher.generateHash(password);

    // Crear usuario con hash
    final user = User(
      name: name,
      email: email,
      password: passwordData['hash']!,
      passwordSalt: passwordData['salt']!,
      phone: phone,
      avatar: avatar,
    );

    final userId = await DatabaseService().insertUser(user);
    
    // Enviar email de bienvenida
    try {
      await EmailService().sendWelcomeEmail(email, name);
    } catch (e) {
      print('Error enviando email de bienvenida: $e');
    }
    
    // Iniciar sesión automáticamente después del registro
    await _persistSession(userId, email);
    
    return user.copyWith(id: userId);
  }

  // ========== LOGIN CON VERIFICACIÓN DE HASH ==========
  Future<User?> login(String email, String password) async {
    // 1. Validar formato de email
    if (!_isValidEmail(email)) {
      throw Exception('Formato de email inválido');
    }

    // 2. Buscar usuario
    final user = await DatabaseService().getUserByEmail(email);
    if (user == null) {
      throw Exception('Usuario no encontrado');
    }

    // 3. Verificar contraseña con hash
    if (user.passwordSalt == null || user.passwordSalt!.isEmpty) {
      // Migración: usuario antiguo sin hash
      if (user.password != password) {
        throw Exception('Contraseña incorrecta');
      }
      // Actualizar a hash
      final passwordData = PasswordHasher.generateHash(password);
      final updatedUser = user.copyWith(
        password: passwordData['hash']!,
        passwordSalt: passwordData['salt']!,
      );
      await DatabaseService().updateUser(updatedUser);
    } else {
      // Verificación con hash
      final isValid = PasswordHasher.verifyPassword(
        password, 
        user.password, 
        user.passwordSalt!
      );
      if (!isValid) {
        throw Exception('Contraseña incorrecta');
      }
    }

    // 4. Persistir sesión
    await _persistSession(user.id!, email);
    
    return user;
  }

  // ========== GOOGLE SIGN IN SIMULADO ==========
  Future<User?> signInWithGoogle() async {
    try {
      print('🔐 Iniciando Google Sign-In...');
      
      // MODO SIMULADO
      print('✅ [MODO SIMULADO] Google Sign-In exitoso');
      
      // Crear usuario simulado de Google
      final email = "usuario.google@gmail.com";
      final name = "Usuario Google";
      final avatar = "https://example.com/avatar.jpg";
      final googleId = "google_${DateTime.now().millisecondsSinceEpoch}";

      // Buscar usuario existente por email
      User? user = await DatabaseService().getUserByEmail(email);
      
      if (user == null) {
        print('👤 Creando nuevo usuario para Google Sign-In...');
        
        // Crear nuevo usuario si no existe
        final passwordData = PasswordHasher.generateHash(
          'google_${DateTime.now().millisecondsSinceEpoch}'
        );

        user = User(
          name: name,
          email: email,
          password: passwordData['hash']!,
          passwordSalt: passwordData['salt']!,
          phone: 'N/A',
          avatar: avatar,
          socialProvider: 'google',
          socialId: googleId,
        );
        
        final userId = await DatabaseService().insertUser(user);
        user = user.copyWith(id: userId);
        
        print('✅ Nuevo usuario Google creado con ID: $userId');
      } else {
        print('👤 Usuario Google existente encontrado');
      }

      await _persistSession(user.id!, email);
      
      print('✅ Sesión Google persistida para usuario: $email');
      
      return user;
    } catch (e) {
      print('❌ Error en Google Sign-In: $e');
      
      final email = "backup.google@gmail.com";
      final name = "Usuario Google Backup";
      
      User? user = await DatabaseService().getUserByEmail(email);
      if (user == null) {
        final passwordData = PasswordHasher.generateHash('google_backup');
        user = User(
          name: name,
          email: email,
          password: passwordData['hash']!,
          passwordSalt: passwordData['salt']!,
          phone: 'N/A',
          socialProvider: 'google',
        );
        final userId = await DatabaseService().insertUser(user);
        user = user.copyWith(id: userId);
      }
      
      await _persistSession(user.id!, email);
      return user;
    }
  }

  Future<void> googleSignOut() async {
    try {
      await _googleSignIn.signOut();
      print('✅ Sesión de Google cerrada');
    } catch (e) {
      print('❌ Error cerrando sesión de Google: $e');
    }
  }

  Future<void> requestPasswordReset(String email) async {
    if (!_isValidEmail(email)) {
      throw Exception('Formato de email inválido');
    }

    final user = await DatabaseService().getUserByEmail(email);
    if (user == null) {
      throw Exception('No existe una cuenta con este email');
    }

    // Generar token único
    final token = _generateResetToken();
    final expiresAt = DateTime.now().add(Duration(hours: 24));

    final resetToken = PasswordResetToken(
      email: email,
      token: token,
      expiresAt: expiresAt,
    );

    // Guardar token en base de datos
    await DatabaseService().insertPasswordResetToken(resetToken);

    print('🔑 Token de recuperación generado para: $email');

    try {
      await EmailService().sendPasswordResetEmail(
        email: email,
        token: token,
      );
    } catch (e) {
      print('❌ Error enviando email de recuperación: $e');
      rethrow;
    }
  }

  Future<void> resetPassword({
    required String email,
    required String token,
    required String newPassword,
  }) async {
    if (newPassword.length < 6) {
      throw Exception('La contraseña debe tener al menos 6 caracteres');
    }

    final isValid = await DatabaseService().validateResetToken(email, token);
    if (!isValid) {
      throw Exception('Token inválido o expirado');
    }

    final passwordData = PasswordHasher.generateHash(newPassword);
    final user = await DatabaseService().getUserByEmail(email);
    if (user == null) {
      throw Exception('Usuario no encontrado');
    }

    final updatedUser = user.copyWith(
      password: passwordData['hash']!,
      passwordSalt: passwordData['salt']!,
    );
    await DatabaseService().updateUser(updatedUser);

    await DatabaseService().markResetTokenAsUsed(email, token);

    print('✅ Contraseña actualizada para: $email');
  }

  Future<void> _persistSession(int userId, String email) async {
    final prefs = await SharedPreferences.getInstance();
    await prefs.setBool(_authKey, true);
    await prefs.setInt(_userIdKey, userId);
    await prefs.setString(_userEmailKey, email);
  }

  Future<bool> isLoggedIn() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getBool(_authKey) ?? false;
  }

  Future<int?> getCurrentUserId() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getInt(_userIdKey);
  }

  Future<String?> getCurrentUserEmail() async {
    final prefs = await SharedPreferences.getInstance();
    return prefs.getString(_userEmailKey);
  }

  Future<User?> getCurrentUser() async {
    final userId = await getCurrentUserId();
    if (userId == null) return null;
    return await DatabaseService().getUserById(userId);
  }

  Future<void> logout() async {
    print('🚪 Cerrando sesión...');
    
    await googleSignOut();
    
    final prefs = await SharedPreferences.getInstance();
    await prefs.remove(_authKey);
    await prefs.remove(_userIdKey);
    await prefs.remove(_userEmailKey);
    
    print('✅ Sesión cerrada completamente');
  }

  String _generateResetToken() {
    final random = DateTime.now().millisecondsSinceEpoch;
    return 'RESET_${random}_${_generateRandomString(12)}';
  }

  String _generateRandomString(int length) {
    const chars = 'ABCDEFGHIJKLMNOPQRSTUVWXYZabcdefghijklmnopqrstuvwxyz0123456789';
    final random = DateTime.now().microsecondsSinceEpoch;
    final result = StringBuffer();
    
    for (var i = 0; i < length; i++) {
      result.write(chars[(random + i) % chars.length]);
    }
    
    return result.toString();
  }

  bool _isValidEmail(String email) {
    final emailRegex = RegExp(r'^[a-zA-Z0-9._%+-]+@[a-zA-Z0-9.-]+\.[a-zA-Z]{2,}$');
    return emailRegex.hasMatch(email);
  }

  bool _isValidPhone(String phone) {
    if (phone == 'N/A') return true;
    final phoneRegex = RegExp(r'^[0-9+\-\s()]{10,}$');
    return phoneRegex.hasMatch(phone);
  }

  Future<void> debugUsers() async {
    final users = await DatabaseService().getAllUsers(); 
    print('--- DEBUG USUARIOS ---');
    print('Usuarios en BD: ${users.length}');
    for (var user in users) {
      print('User ID: ${user.id}, Email: ${user.email}, Name: ${user.name}, Social: ${user.socialProvider}');
    }
    print('----------------------');
  }
}