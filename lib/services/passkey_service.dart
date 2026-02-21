import 'dart:convert';
import 'package:crypto/crypto.dart';

/// Hashes the security passkey for storage.
/// Uses SHA-256 with userId as salt so each user's hash is unique.
String hashPasskey(String userId, String passkey) {
  final bytes = utf8.encode('$userId:$passkey');
  final digest = sha256.convert(bytes);
  return digest.toString();
}

/// Verifies the entered passkey against the stored hash.
bool verifyPasskey(String userId, String storedHash, String enteredPasskey) {
  final computedHash = hashPasskey(userId, enteredPasskey);
  return storedHash == computedHash;
}
