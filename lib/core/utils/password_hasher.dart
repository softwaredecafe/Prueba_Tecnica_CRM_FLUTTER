import 'dart:convert';
import 'package:crypto/crypto.dart';

class PasswordHasher {
  static String generateSalt() {
    final random = DateTime.now().millisecondsSinceEpoch;
    final randomValue = '${random}${DateTime.now().microsecondsSinceEpoch}';
    final bytes = utf8.encode(randomValue);
    return sha256.convert(bytes).toString().substring(0, 16);
  }

  static String hashPassword(String password, String salt) {
    final bytes = utf8.encode('$password$salt${salt.length}');
    return sha256.convert(bytes).toString();
  }

  static bool verifyPassword(String password, String hash, String salt) {
    return hashPassword(password, salt) == hash;
  }

  static Map<String, String> generateHash(String password) {
    final salt = generateSalt();
    final hash = hashPassword(password, salt);
    return {
      'hash': hash,
      'salt': salt,
    };
  }
}