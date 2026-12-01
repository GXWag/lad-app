import 'dart:convert';
import 'dart:math';
import 'dart:typed_data';

import 'package:cryptography/cryptography.dart';

class SyncCryptoException implements Exception {
  SyncCryptoException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SyncCrypto {
  static const int saltLength = 16;
  static const int memory = 32768;
  static const int iterations = 3;
  static const int parallelism = 2;

  Uint8List randomBytes(int length) {
    final random = Random.secure();
    return Uint8List.fromList(
      List<int>.generate(length, (_) => random.nextInt(256)),
    );
  }

  Future<Uint8List> deriveKey({
    required String passphrase,
    required Uint8List salt,
    int memoryCost = memory,
    int iterationCount = iterations,
    int parallelismCount = parallelism,
  }) async {
    final algorithm = Argon2id(
      memory: memoryCost,
      iterations: iterationCount,
      parallelism: parallelismCount,
      hashLength: 32,
    );
    final key = await algorithm.deriveKey(
      secretKey: SecretKey(utf8.encode(passphrase)),
      nonce: salt,
    );
    return Uint8List.fromList(await key.extractBytes());
  }

  Future<Map<String, dynamic>> encryptMap(
    Map<String, dynamic> value,
    Uint8List key,
  ) async {
    final algorithm = Xchacha20.poly1305Aead();
    final nonce = algorithm.newNonce();
    final box = await algorithm.encrypt(
      utf8.encode(jsonEncode(value)),
      secretKey: SecretKey(key),
      nonce: nonce,
    );
    return {
      'v': 1,
      'n': base64Encode(nonce),
      'c': base64Encode(box.cipherText),
      'm': base64Encode(box.mac.bytes),
    };
  }

  Future<Map<String, dynamic>> decryptMap(
    Map<String, dynamic> envelope,
    Uint8List key,
  ) async {
    try {
      final nonce = base64Decode(envelope['n'] as String);
      final cipherText = base64Decode(envelope['c'] as String);
      final mac = Mac(base64Decode(envelope['m'] as String));
      final algorithm = Xchacha20.poly1305Aead();
      final clear = await algorithm.decrypt(
        SecretBox(cipherText, nonce: nonce, mac: mac),
        secretKey: SecretKey(key),
      );
      final decoded = jsonDecode(utf8.decode(clear));
      if (decoded is! Map<String, dynamic>) {
        throw SyncCryptoException('Некорректный формат данных');
      }
      return decoded;
    } on SecretBoxAuthenticationError {
      throw SyncCryptoException(
        'Неверная парольная фраза или повреждённые данные',
      );
    }
  }
}
