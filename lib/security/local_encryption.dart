import 'dart:convert';
import 'dart:math';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypts local health data at rest with an AES-CBC key kept in the
/// platform keystore (Keychain on iOS, Keystore-backed storage on Android).
class LocalEncryption {
  LocalEncryption({FlutterSecureStorage? storage})
    : _storage = storage ?? const FlutterSecureStorage();

  static const String keyName = 'wave.encryption_key';
  static const String _prefix = 'v1:';
  static const int _keyLengthBytes = 32;

  final FlutterSecureStorage _storage;

  Future<String> _readOrCreateKey() async {
    final existing = await _storage.read(key: keyName);
    if (existing != null && existing.isNotEmpty) {
      return existing;
    }
    final random = Random.secure();
    final bytes = List<int>.generate(
      _keyLengthBytes,
      (_) => random.nextInt(256),
    );
    final generated = base64Encode(bytes);
    await _storage.write(key: keyName, value: generated);
    return generated;
  }

  Future<enc.Encrypter> _encrypter() async {
    final key = enc.Key(base64Decode(await _readOrCreateKey()));
    return enc.Encrypter(enc.AES(key, mode: enc.AESMode.cbc));
  }

  /// Returns a versioned ciphertext payload (`v1:<iv>:<ciphertext>`).
  Future<String> encrypt(String plaintext) async {
    final encrypter = await _encrypter();
    final iv = enc.IV.fromSecureRandom(16);
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    return '$_prefix${iv.base64}:${encrypted.base64}';
  }

  /// Decrypts a payload produced by [encrypt]. Returns null for missing,
  /// malformed, or undecryptable data.
  Future<String?> decrypt(String? payload) async {
    if (payload == null || !payload.startsWith(_prefix)) {
      return null;
    }
    final parts = payload.substring(_prefix.length).split(':');
    if (parts.length != 2) {
      return null;
    }
    try {
      final encrypter = await _encrypter();
      final iv = enc.IV.fromBase64(parts[0]);
      return encrypter.decrypt64(parts[1], iv: iv);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteKey() => _storage.delete(key: keyName);
}
