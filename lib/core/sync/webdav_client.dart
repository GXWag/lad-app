import 'dart:convert';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:xml/xml.dart';

class WebDavException implements Exception {
  WebDavException(this.statusCode, this.message);

  final int statusCode;
  final String message;

  @override
  String toString() => 'WebDAV $statusCode: $message';
}

class WebDavResource {
  const WebDavResource({
    required this.name,
    required this.path,
    required this.isDirectory,
    this.size,
  });

  final String name;
  final String path;
  final bool isDirectory;
  final int? size;
}

class WebDavClient {
  WebDavClient({
    required this.baseUrl,
    required this.username,
    required this.password,
    http.Client? client,
  }) : _client = client ?? http.Client();

  final String baseUrl;
  final String username;
  final String password;
  final http.Client _client;

  static const _propfindBody =
      '<?xml version="1.0" encoding="utf-8"?>'
      '<d:propfind xmlns:d="DAV:">'
      '<d:prop><d:resourcetype/><d:getcontentlength/><d:getlastmodified/></d:prop>'
      '</d:propfind>';

  Map<String, String> get _authHeaders => {
    'Authorization':
        'Basic ${base64Encode(utf8.encode('$username:$password'))}',
  };

  void close() => _client.close();

  Uri _uri(String path, {bool directory = false}) {
    var normalized = path.startsWith('/') ? path : '/$path';
    if (directory && !normalized.endsWith('/')) normalized = '$normalized/';
    final encoded = normalized
        .split('/')
        .map((segment) => Uri.encodeComponent(segment))
        .join('/');
    final root = baseUrl.replaceAll(RegExp(r'/+$'), '');
    return Uri.parse('$root$encoded');
  }

  Future<http.Response> _request(
    String method,
    String path, {
    String? body,
    Map<String, String>? headers,
    bool directory = false,
  }) async {
    final request = http.Request(method, _uri(path, directory: directory));
    request.headers.addAll(_authHeaders);
    if (headers != null) request.headers.addAll(headers);
    if (body != null) request.body = body;
    final streamed = await _client.send(request);
    return http.Response.fromStream(streamed);
  }

  Future<void> test() async {
    final response = await _request(
      'PROPFIND',
      '/',
      body: _propfindBody,
      headers: {'Depth': '0', 'Content-Type': 'application/xml; charset=utf-8'},
      directory: true,
    );
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(
        response.statusCode,
        'Проверь логин и пароль приложения',
      );
    }
    if (response.statusCode != 207 && response.statusCode != 200) {
      throw WebDavException(
        response.statusCode,
        'Сервер WebDAV не принял подключение',
      );
    }
  }

  Future<bool> exists(String path) async {
    final response = await _request(
      'PROPFIND',
      path,
      body: _propfindBody,
      headers: {'Depth': '0', 'Content-Type': 'application/xml; charset=utf-8'},
    );
    if (response.statusCode == 207) return true;
    if (response.statusCode == 404) return false;
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(response.statusCode, 'Нет доступа к облаку');
    }
    return false;
  }

  Future<void> ensureFolder(String path) async {
    final segments = path.split('/').where((segment) => segment.isNotEmpty);
    final buffer = StringBuffer();
    for (final segment in segments) {
      buffer.write('/$segment');
      await mkdir(buffer.toString());
    }
  }

  Future<void> mkdir(String path) async {
    final response = await _request('MKCOL', path, directory: true);
    final code = response.statusCode;
    if (code == 200 || code == 201 || code == 204 || code == 405) return;
    if (code == 401 || code == 403) {
      throw WebDavException(code, 'Нет доступа к облаку');
    }
    if (code == 409) {
      throw WebDavException(code, 'Родительская папка не создана');
    }
    throw WebDavException(code, 'Не удалось создать папку');
  }

  Future<List<WebDavResource>> list(String path) async {
    final response = await _request(
      'PROPFIND',
      path,
      body: _propfindBody,
      headers: {'Depth': '1', 'Content-Type': 'application/xml; charset=utf-8'},
      directory: true,
    );
    if (response.statusCode == 404) return const [];
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(response.statusCode, 'Нет доступа к облаку');
    }
    if (response.statusCode != 207) {
      throw WebDavException(
        response.statusCode,
        'Не удалось получить список файлов',
      );
    }

    final document = XmlDocument.parse(response.body);
    final resources = <WebDavResource>[];
    final requested = Uri.decodeFull(path).replaceAll(RegExp(r'/+$'), '');
    for (final element in document.descendants.whereType<XmlElement>()) {
      if (element.localName != 'response') continue;
      final hrefElement = _firstDescendant(element, 'href');
      if (hrefElement == null) continue;
      final href = Uri.decodeFull(hrefElement.innerText);
      final uri = Uri.parse(href);
      final resourcePath = uri.path;
      final normalized = resourcePath.replaceAll(RegExp(r'/+$'), '');
      if (normalized == requested) continue;
      final isDirectory = element.descendants.whereType<XmlElement>().any(
        (child) => child.localName == 'collection',
      );
      final parts = normalized.split('/').where((s) => s.isNotEmpty).toList();
      if (parts.isEmpty) continue;
      final name = parts.last;
      final sizeElement = _firstDescendant(element, 'getcontentlength');
      final size = sizeElement == null
          ? null
          : int.tryParse(sizeElement.innerText.trim());
      resources.add(
        WebDavResource(
          name: name,
          path: resourcePath,
          isDirectory: isDirectory,
          size: size,
        ),
      );
    }
    return resources;
  }

  Future<Uint8List?> download(String path) async {
    final response = await _client.get(_uri(path), headers: _authHeaders);
    if (response.statusCode == 404) return null;
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(response.statusCode, 'Нет доступа к облаку');
    }
    if (response.statusCode != 200) {
      throw WebDavException(response.statusCode, 'Не удалось скачать файл');
    }
    return response.bodyBytes;
  }

  Future<void> upload(
    String path,
    Uint8List bytes, {
    String contentType = 'application/octet-stream',
  }) async {
    final response = await _client.put(
      _uri(path),
      headers: {..._authHeaders, 'Content-Type': contentType},
      body: bytes,
    );
    if (response.statusCode == 200 ||
        response.statusCode == 201 ||
        response.statusCode == 204) {
      return;
    }
    if (response.statusCode == 401 || response.statusCode == 403) {
      throw WebDavException(response.statusCode, 'Нет доступа к облаку');
    }
    throw WebDavException(
      response.statusCode,
      'Не удалось загрузить файл в облако',
    );
  }

  Future<void> remove(String path) async {
    final response = await _client.delete(_uri(path), headers: _authHeaders);
    if (response.statusCode == 200 ||
        response.statusCode == 204 ||
        response.statusCode == 404) {
      return;
    }
    throw WebDavException(response.statusCode, 'Не удалось удалить файл');
  }

  XmlElement? _firstDescendant(XmlElement parent, String localName) {
    for (final element in parent.descendants.whereType<XmlElement>()) {
      if (element.localName == localName) return element;
    }
    return null;
  }
}
