import 'dart:convert';
import 'dart:typed_data';

import 'package:encrypt/encrypt.dart' as enc;
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:wave/security/local_encryption.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  setUp(() {
    FlutterSecureStorage.setMockInitialValues({});
  });

  test('encrypts and decrypts plaintext with a versioned payload', () async {
    final encryption = LocalEncryption();
    final ciphertext = await encryption.encrypt('{"entries":["Water"]}');

    expect(ciphertext, startsWith('v2:'));
    expect(ciphertext, isNot(contains('Water')));
    expect(await encryption.decrypt(ciphertext), '{"entries":["Water"]}');
  });

  test('rejects tampered v2 ciphertext', () async {
    final encryption = LocalEncryption();
    final ciphertext = await encryption.encrypt('hydration');
    final parts = ciphertext.split(':');
    final bytes = base64Decode(parts[2]);
    bytes[bytes.length - 1] ^= 0xff;
    final tampered = '${parts[0]}:${parts[1]}:${base64Encode(bytes)}';

    expect(await encryption.decrypt(tampered), isNull);
  });

  test('decrypts legacy v1 CBC payloads and encrypts new data with v2', () async {
    final keyBytes = Uint8List.fromList(List<int>.generate(32, (i) => i + 1));
    FlutterSecureStorage.setMockInitialValues({
      LocalEncryption.keyName: base64Encode(keyBytes),
    });
    final legacyEncrypter = enc.Encrypter(
      enc.AES(enc.Key(keyBytes), mode: enc.AESMode.cbc),
    );
    final iv = enc.IV.fromSecureRandom(16);
    final legacy =
        'v1:${iv.base64}:${legacyEncrypter.encrypt('legacy data', iv: iv).base64}';

    final encryption = LocalEncryption();

    expect(await encryption.decrypt(legacy), 'legacy data');
    final fresh = await encryption.encrypt('fresh');
    expect(fresh, startsWith('v2:'));
  });

  test('reuses the stored key across instances', () async {
    final first = LocalEncryption();
    final ciphertext = await first.encrypt('hydration');
    final second = LocalEncryption();

    expect(await second.decrypt(ciphertext), 'hydration');
  });

  test(
    'decrypt returns null for malformed or unrecoverable payloads',
    () async {
      final encryption = LocalEncryption();

      expect(await encryption.decrypt(null), isNull);
      expect(await encryption.decrypt('plain text'), isNull);
      expect(await encryption.decrypt('v1:onlyone'), isNull);
      expect(await encryption.decrypt('v1:not-base64:not-base64'), isNull);
      expect(await encryption.decrypt('v2:onlyone'), isNull);
      expect(await encryption.decrypt('v2:not-base64:not-base64'), isNull);
    },
  );

  test('deleteKey makes old ciphertext undecryptable', () async {
    final encryption = LocalEncryption();
    final ciphertext = await encryption.encrypt('hydration');
    await encryption.deleteKey();

    expect(await encryption.decrypt(ciphertext), isNull);
  });
}
