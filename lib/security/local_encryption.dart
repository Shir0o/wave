import 'dart:convert';
import 'dart:math';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Encrypts local health data at rest with authenticated AES-256-GCM using a
/// key kept in the platform keystore (Keychain on iOS, Keystore-backed storage
/// on Android). Legacy AES-CBC `v1:` payloads remain decryptable for upgrade.
class LocalEncryption {
  LocalEncryption({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.unlocked_this_device,
            ),
          );

  static const String keyName = 'wave.encryption_key';
  static const String _prefix = 'v2:';
  static const String _legacyPrefix = 'v1:';
  static const int _keyLengthBytes = 32;
  static const int _ivLengthBytes = 12;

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

  Future<enc.Encrypter> _encrypter(enc.AESMode mode) async {
    final key = enc.Key(base64Decode(await _readOrCreateKey()));
    return enc.Encrypter(enc.AES(key, mode: mode));
  }

  /// Returns an authenticated ciphertext payload (`v2:<iv>:<ciphertext>`).
  Future<String> encrypt(String plaintext) async {
    final encrypter = await _encrypter(enc.AESMode.gcm);
    final iv = enc.IV.fromSecureRandom(_ivLengthBytes);
    final encrypted = encrypter.encrypt(plaintext, iv: iv);
    return '$_prefix${iv.base64}:${encrypted.base64}';
  }

  /// Whether [payload] was produced by the legacy unauthenticated cipher.
  bool isLegacyPayload(String payload) => payload.startsWith(_legacyPrefix);

  /// Decrypts v2 AES-GCM payloads and legacy v1 AES-CBC payloads. Returns null
  /// for missing, malformed, tampered, or undecryptable data.
  Future<String?> decrypt(String? payload) async {
    if (payload == null) {
      return null;
    }
    final String prefix;
    final enc.AESMode mode;
    if (payload.startsWith(_prefix)) {
      prefix = _prefix;
      mode = enc.AESMode.gcm;
    } else if (payload.startsWith(_legacyPrefix)) {
      prefix = _legacyPrefix;
      mode = enc.AESMode.cbc;
    } else {
      return null;
    }
    final parts = payload.substring(prefix.length).split(':');
    if (parts.length != 2) {
      return null;
    }
    try {
      final encrypter = await _encrypter(mode);
      final iv = enc.IV.fromBase64(parts[0]);
      return encrypter.decrypt64(parts[1], iv: iv);
    } catch (_) {
      return null;
    }
  }

  Future<void> deleteKey() => _storage.delete(key: keyName);
}
