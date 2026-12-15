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

    expect(ciphertext, startsWith('v1:'));
    expect(ciphertext, isNot(contains('Water')));
    expect(await encryption.decrypt(ciphertext), '{"entries":["Water"]}');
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
    },
  );

  test('deleteKey makes old ciphertext undecryptable', () async {
    final encryption = LocalEncryption();
    final ciphertext = await encryption.encrypt('hydration');
    await encryption.deleteKey();

    expect(await encryption.decrypt(ciphertext), isNull);
  });
}
