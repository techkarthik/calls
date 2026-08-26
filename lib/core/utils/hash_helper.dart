import 'dart:convert';
import 'package:crypto/crypto.dart';
import '../constants/app_config.dart';

class HashHelper {
  /// Hashes a password string with SHA-256 and the application secret salt.
  static String hashPassword(String password) {
    final saltedBytes = utf8.encode('$password:${AppConfig.salt}');
    final digest = sha256.convert(saltedBytes);
    return digest.toString();
  }

  /// Verifies a plain text password against a stored SHA-256 hash.
  static bool verifyPassword(String password, String hash) {
    return hashPassword(password) == hash;
  }
}
