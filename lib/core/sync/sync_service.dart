import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:http/http.dart' as http;

import '../db/app_database.dart';
import 'sync_crypto.dart';
import 'webdav_client.dart';

const String mailRuWebDavUrl = 'https://webdav.cloud.mail.ru';
const String _folder = '/lad-app';
const String _keyFile = '$_folder/key.json';
const String _devicesFolder = '$_folder/devices';
const String _secureLogin = 'lad_sync_login';
const String _securePassword = 'lad_sync_password';
const String _secureKey = 'lad_sync_key';

class SyncException implements Exception {
  SyncException(this.message);

  final String message;

  @override
  String toString() => message;
}

class SavedSync {
  const SavedSync({
    required this.login,
    required this.password,
    required this.key,
  });

  final String login;
  final String password;
  final Uint8List key;
}

class SyncSnapshot {
  const SyncSnapshot({
    required this.deviceId,
    required this.createdAt,
    required this.tables,
  });

  final String deviceId;
  final int createdAt;
  final Map<String, List<Map<String, Object?>>> tables;

  factory SyncSnapshot.fromMap(Map<String, dynamic> map) {
    final rawTables = map['tables'];
    if (rawTables is! Map) {
      throw SyncException('Повреждён снимок данных');
    }
    final tables = <String, List<Map<String, Object?>>>{};
    rawTables.forEach((key, value) {
      if (value is! List) return;
      tables[key as String] = value
          .whereType<Map>()
          .map((row) => Map<String, Object?>.from(row))
          .toList();
    });
    return SyncSnapshot(
      deviceId: map['device_id'] as String? ?? 'unknown',
      createdAt: map['created_at'] as int? ?? 0,
      tables: tables,
    );
  }
}

class SyncResult {
  const SyncResult({
    required this.importedRows,
    required this.remoteSnapshots,
    required this.uploadedFile,
    required this.completedAt,
  });

  final int importedRows;
  final int remoteSnapshots;
  final String uploadedFile;
  final DateTime completedAt;
}

class SyncService {
  SyncService({
    required this.db,
    required this.deviceId,
    FlutterSecureStorage? storage,
  }) : _storage = storage ?? const FlutterSecureStorage();

  final AppDatabase db;
  final String deviceId;
  final FlutterSecureStorage _storage;
  final SyncCrypto _crypto = SyncCrypto();

  Future<SavedSync?> loadSaved() async {
    try {
      final login = await _storage.read(key: _secureLogin);
      final password = await _storage.read(key: _securePassword);
      final key = await _storage.read(key: _secureKey);
      if (login == null || password == null || key == null) return null;
      return SavedSync(
        login: login,
        password: password,
        key: Uint8List.fromList(base64Decode(key)),
      );
    } catch (error) {
      throw SyncException('Не удалось прочитать сохранённые данные: $error');
    }
  }

  Future<void> saveSaved(String login, String password, Uint8List key) async {
    await _storage.write(key: _secureLogin, value: login);
    await _storage.write(key: _securePassword, value: password);
    await _storage.write(key: _secureKey, value: base64Encode(key));
  }

  Future<void> clearSaved() async {
    await _storage.delete(key: _secureLogin);
    await _storage.delete(key: _securePassword);
    await _storage.delete(key: _secureKey);
  }

  Future<void> testConnection(String login, String password) async {
    final client = _client(login, password);
    try {
      await client.test();
    } catch (error) {
      throw _friendly(error);
    } finally {
      client.close();
    }
  }

  Future<SyncResult> createWorkspace({
    required String login,
    required String password,
    required String passphrase,
  }) async {
    if (passphrase.length < 8) {
      throw SyncException('Парольная фраза должна быть не короче 8 символов');
    }
    if (deviceId.isEmpty) {
      throw SyncException('Не удалось определить устройство');
    }
    final client = _client(login, password);
    try {
      await client.test();
      await client.ensureFolder(_folder);
      await client.ensureFolder(_devicesFolder);
      if (await client.exists(_keyFile)) {
        throw SyncException(
          'Облако уже настроено. Выбери «Подключиться», чтобы присоединиться.',
        );
      }

      final salt = _crypto.randomBytes(SyncCrypto.saltLength);
      final key = await _crypto.deriveKey(passphrase: passphrase, salt: salt);
      final check = await _crypto.encryptMap({'check': 'lad'}, key);
      final keyData = {
        'v': 1,
        'kdf': 'argon2id',
        'salt': base64Encode(salt),
        'memory': SyncCrypto.memory,
        'iterations': SyncCrypto.iterations,
        'parallelism': SyncCrypto.parallelism,
        'check': check,
      };
      await client.upload(
        _keyFile,
        Uint8List.fromList(utf8.encode(jsonEncode(keyData))),
        contentType: 'application/json',
      );
      await saveSaved(login, password, key);
      final uploaded = await _uploadSnapshot(client, key);
      await _markSynced();
      return SyncResult(
        importedRows: 0,
        remoteSnapshots: 0,
        uploadedFile: uploaded,
        completedAt: DateTime.now(),
      );
    } catch (error) {
      if (error is SyncException) rethrow;
      throw _friendly(error);
    } finally {
      client.close();
    }
  }

  Future<SyncResult> joinWorkspace({
    required String login,
    required String password,
    required String passphrase,
  }) async {
    if (deviceId.isEmpty) {
      throw SyncException('Не удалось определить устройство');
    }
    final client = _client(login, password);
    try {
      await client.test();
      final keyBytes = await client.download(_keyFile);
      if (keyBytes == null) {
        throw SyncException(
          'В облаке ещё нет рабочего пространства. Создай его на первом устройстве.',
        );
      }
      final keyData = jsonDecode(utf8.decode(keyBytes)) as Map<String, dynamic>;
      final salt = base64Decode(keyData['salt'] as String);
      final key = await _crypto.deriveKey(
        passphrase: passphrase,
        salt: salt,
        memoryCost: keyData['memory'] as int? ?? SyncCrypto.memory,
        iterationCount: keyData['iterations'] as int? ?? SyncCrypto.iterations,
        parallelismCount:
            keyData['parallelism'] as int? ?? SyncCrypto.parallelism,
      );
      final check = keyData['check'];
      if (check is! Map) {
        throw SyncException('Повреждён файл ключа в облаке');
      }
      try {
        final verified = await _crypto.decryptMap(
          Map<String, dynamic>.from(check),
          key,
        );
        if (verified['check'] != 'lad') {
          throw SyncException('Неверная парольная фраза');
        }
      } on SyncCryptoException {
        throw SyncException(
          'Неверная парольная фраза. Проверь раскладку и попробуй снова.',
        );
      }

      final snapshots = await _downloadLatestSnapshots(client, key);
      if (snapshots.isEmpty) {
        throw SyncException(
          'В облаке пока нет данных. Сначала синхронизируй первое устройство.',
        );
      }
      final merged = _mergeSnapshots(snapshots);
      if (merged.isEmpty) {
        throw SyncException('В облаке нет данных для подключения');
      }

      final imported = await db.replaceSyncTables(merged);
      await client.ensureFolder(_devicesFolder);
      final uploaded = await _uploadSnapshot(client, key);
      await _markSynced();
      await saveSaved(login, password, key);
      return SyncResult(
        importedRows: imported,
        remoteSnapshots: snapshots.length,
        uploadedFile: uploaded,
        completedAt: DateTime.now(),
      );
    } catch (error) {
      if (error is SyncException) rethrow;
      throw _friendly(error);
    } finally {
      client.close();
    }
  }

  Future<SyncResult> syncSaved() async {
    final saved = await loadSaved();
    if (saved == null) {
      throw SyncException('Синхронизация не настроена');
    }
    return syncWith(
      login: saved.login,
      password: saved.password,
      key: saved.key,
    );
  }

  Future<SyncResult> syncWith({
    required String login,
    required String password,
    required Uint8List key,
  }) async {
    if (deviceId.isEmpty) {
      throw SyncException('Не удалось определить устройство');
    }
    final client = _client(login, password);
    try {
      await client.test();
      await client.ensureFolder(_folder);
      await client.ensureFolder(_devicesFolder);
      if (!await client.exists(_keyFile)) {
        throw SyncException(
          'В облаке нет ключа. Настрой синхронизацию заново.',
        );
      }
      final snapshots = await _downloadLatestSnapshots(client, key);
      final merged = _mergeSnapshots(snapshots);
      final imported = merged.isEmpty ? 0 : await db.mergeSyncTables(merged);
      final uploaded = await _uploadSnapshot(client, key);
      await _markSynced();
      return SyncResult(
        importedRows: imported,
        remoteSnapshots: snapshots.length,
        uploadedFile: uploaded,
        completedAt: DateTime.now(),
      );
    } catch (error) {
      if (error is SyncException) rethrow;
      throw _friendly(error);
    } finally {
      client.close();
    }
  }

  Future<void> disconnect() async {
    await clearSaved();
    await db.setSetting('sync_provider', '');
    await db.setSetting('sync_last_at', '');
  }

  WebDavClient _client(String login, String password) {
    return WebDavClient(
      baseUrl: mailRuWebDavUrl,
      username: login,
      password: password,
    );
  }

  Future<List<SyncSnapshot>> _downloadLatestSnapshots(
    WebDavClient client,
    Uint8List key,
  ) async {
    final devices = await client.list(_devicesFolder);
    final snapshots = <SyncSnapshot>[];
    for (final device in devices.where((resource) => resource.isDirectory)) {
      final files = await client.list(device.path);
      final snapshotFiles = files
          .where(
            (file) =>
                !file.isDirectory &&
                file.name.startsWith('snapshot-') &&
                file.name.endsWith('.json.enc'),
          )
          .toList();
      if (snapshotFiles.isEmpty) continue;
      snapshotFiles.sort((a, b) {
        final aTime = _snapshotTimestamp(a.name);
        final bTime = _snapshotTimestamp(b.name);
        return bTime.compareTo(aTime);
      });
      final latest = snapshotFiles.first;
      final bytes = await client.download(latest.path);
      if (bytes == null) continue;
      final envelope = jsonDecode(utf8.decode(bytes)) as Map<String, dynamic>;
      final clear = await _crypto.decryptMap(envelope, key);
      snapshots.add(SyncSnapshot.fromMap(clear));
    }
    return snapshots;
  }

  int _snapshotTimestamp(String name) {
    final match = RegExp(r'^snapshot-(\d+)').firstMatch(name);
    return int.tryParse(match?.group(1) ?? '') ?? 0;
  }

  Map<String, List<Map<String, Object?>>> _mergeSnapshots(
    List<SyncSnapshot> snapshots,
  ) {
    final merged = <String, Map<String, Map<String, Object?>>>{};
    for (final snapshot in snapshots) {
      for (final entry in snapshot.tables.entries) {
        final table = merged.putIfAbsent(entry.key, () => {});
        for (final row in entry.value) {
          final id = row['id'] as String?;
          if (id == null) continue;
          final existing = table[id];
          final remoteUpdated = row['updated_at'] as int? ?? 0;
          final localUpdated = existing?['updated_at'] as int? ?? -1;
          if (existing == null || remoteUpdated > localUpdated) {
            table[id] = row;
          }
        }
      }
    }
    return merged.map((table, rows) => MapEntry(table, rows.values.toList()));
  }

  Future<String> _uploadSnapshot(WebDavClient client, Uint8List key) async {
    await client.ensureFolder('$_devicesFolder/$deviceId');
    final now = DateTime.now();
    final tables = await db.exportSyncTables();
    final payload = {
      'v': 1,
      'device_id': deviceId,
      'created_at': now.millisecondsSinceEpoch,
      'tables': tables,
    };
    final envelope = await _crypto.encryptMap(payload, key);
    final name = 'snapshot-${now.millisecondsSinceEpoch}.json.enc';
    await client.upload(
      '$_devicesFolder/$deviceId/$name',
      Uint8List.fromList(utf8.encode(jsonEncode(envelope))),
      contentType: 'application/json',
    );
    return name;
  }

  Future<void> _markSynced() async {
    await db.setSetting('sync_provider', 'mailru');
    await db.setSetting(
      'sync_last_at',
      DateTime.now().millisecondsSinceEpoch.toString(),
    );
  }

  SyncException _friendly(Object error) {
    if (error is SyncException) return error;
    if (error is SyncCryptoException) return SyncException(error.message);
    if (error is WebDavException) {
      if (error.statusCode == 401 || error.statusCode == 403) {
        return SyncException(
          'Неверный логин или пароль приложения. Нужен пароль для внешнего приложения Mail.ru, не основной пароль.',
        );
      }
      return SyncException(error.message);
    }
    if (error is SocketException || error is http.ClientException) {
      return SyncException('Нет связи с облаком. Проверь интернет.');
    }
    return SyncException('Ошибка синхронизации: $error');
  }
}
