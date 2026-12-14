import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:typed_data';

import 'package:http/http.dart' as http;
import 'package:injectable/injectable.dart';

import '../error/exceptions.dart';
import '../utils/diagnostics_log.dart';
import 'hub_credentials_provider.dart';
import 'server_sent_event.dart';

/// Talks HTTP to the hub on the Mac. Every request carries the bearer token.
///
/// Throws data-layer exceptions only; repositories map them to failures.
@lazySingleton
class HubApiClient {
  static const Duration _requestTimeout = Duration(seconds: 20);
  static const Duration _uploadTimeout = Duration(seconds: 40);

  final http.Client _httpClient;
  final HubCredentialsProvider _credentialsProvider;

  HubApiClient(this._httpClient, this._credentialsProvider);

  Future<Map<String, dynamic>> getJson(
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final request = await _authorizedRequest(
      'GET',
      path,
      queryParameters: queryParameters,
    );
    final response = await _send(request).timeout(_requestTimeout);
    final body = await response.stream.bytesToString();
    _throwOnErrorStatus(response.statusCode, body);
    return _decodeObject(body);
  }

  Future<Map<String, dynamic>> postJson(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final request = await _authorizedRequest('POST', path)
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(payload);
    final response = await _send(request).timeout(_requestTimeout);
    final body = await response.stream.bytesToString();
    _throwOnErrorStatus(response.statusCode, body);
    return _decodeObject(body);
  }

  /// Opens a WebSocket to the hub (live speech recognition), with the same
  /// token and Cloudflare Access headers as every request.
  Future<WebSocket> openWebSocket(String path) async {
    final credentials = await _credentialsProvider.readCredentials();
    final base = credentials.baseUri;
    final uri = base.replace(
      scheme: base.scheme == 'https' ? 'wss' : 'ws',
      path: path,
    );
    DiagnosticsLog.write('hub', 'WS ${uri.path}');
    try {
      return await WebSocket.connect(
        uri.toString(),
        headers: {
          'authorization': 'Bearer ${credentials.token}',
          ...?credentials.cloudflareAccess?.headers,
        },
      ).timeout(_requestTimeout);
    } on SocketException catch (error) {
      throw NetworkException(error.message);
    } on WebSocketException catch (error) {
      throw NetworkException(error.message);
    } on TimeoutException {
      throw const NetworkException('The hub took too long to answer');
    }
  }

  /// Downloads a raw response body (a voice note, for example).
  Future<Uint8List> getBytes(String path) async {
    final request = await _authorizedRequest('GET', path);
    final response = await _send(request).timeout(_uploadTimeout);
    final bytes = await response.stream.toBytes();
    if (response.statusCode >= 400) {
      _throwOnErrorStatus(
        response.statusCode,
        utf8.decode(bytes, allowMalformed: true),
      );
    }
    return bytes;
  }

  /// Posts [payload] and returns the raw response body (audio, for example).
  Future<Uint8List> postForBytes(
    String path,
    Map<String, dynamic> payload,
  ) async {
    final request = await _authorizedRequest('POST', path)
      ..headers['content-type'] = 'application/json'
      ..body = jsonEncode(payload);
    final response = await _send(request).timeout(_requestTimeout);
    final bytes = await response.stream.toBytes();
    if (response.statusCode >= 400) {
      _throwOnErrorStatus(
        response.statusCode,
        utf8.decode(bytes, allowMalformed: true),
      );
    }
    return bytes;
  }

  /// Uploads raw [bytes] (audio, for example) and returns the JSON answer.
  Future<Map<String, dynamic>> postBytesForJson(
    String path,
    Uint8List bytes, {
    required String contentType,
  }) async {
    final request = await _authorizedRequest('POST', path)
      ..headers['content-type'] = contentType
      ..bodyBytes = bytes;
    final response = await _send(request).timeout(_uploadTimeout);
    final body = await response.stream.bytesToString();
    _throwOnErrorStatus(response.statusCode, body);
    return _decodeObject(body);
  }

  /// Posts [payload] and yields each Server-Sent Event as it arrives.
  Stream<ServerSentEvent> postEventStream(
    String path,
    Map<String, dynamic> payload,
  ) async* {
    final request = await _authorizedRequest('POST', path)
      ..headers['content-type'] = 'application/json'
      ..headers['accept'] = 'text/event-stream'
      ..body = jsonEncode(payload);
    final response = await _send(request);
    if (response.statusCode != HttpStatus.ok) {
      _throwOnErrorStatus(
        response.statusCode,
        await response.stream.bytesToString(),
      );
    }
    var eventName = 'message';
    final dataLines = <String>[];
    final lines = response.stream
        .transform(utf8.decoder)
        .transform(const LineSplitter());
    await for (final line in lines) {
      if (line.isEmpty) {
        if (dataLines.isNotEmpty) {
          yield ServerSentEvent(name: eventName, data: dataLines.join('\n'));
        }
        eventName = 'message';
        dataLines.clear();
      } else if (line.startsWith('event:')) {
        eventName = line.substring(6).trim();
      } else if (line.startsWith('data:')) {
        dataLines.add(line.substring(5).trimLeft());
      }
    }
  }

  Future<http.Request> _authorizedRequest(
    String method,
    String path, {
    Map<String, String>? queryParameters,
  }) async {
    final credentials = await _credentialsProvider.readCredentials().catchError(
      (Object error) {
        DiagnosticsLog.write('hub', 'credentials unavailable: $error');
        throw error;
      },
    );
    final uri = credentials.baseUri.replace(
      path: path,
      queryParameters: queryParameters,
    );
    return http.Request(method, uri)
      ..headers['authorization'] = 'Bearer ${credentials.token}'
      ..headers.addAll(credentials.cloudflareAccess?.headers ?? const {});
  }

  Future<http.StreamedResponse> _send(http.Request request) async {
    DiagnosticsLog.write('hub', '${request.method} ${request.url.path}');
    try {
      return await _httpClient.send(request);
    } on SocketException catch (error) {
      throw NetworkException(error.message);
    } on http.ClientException catch (error) {
      throw NetworkException(error.message);
    } on TimeoutException {
      throw const NetworkException('The hub took too long to answer');
    }
  }

  void _throwOnErrorStatus(int statusCode, String body) {
    // 403 comes from Cloudflare Access when its service token is missing or wrong.
    if (statusCode == HttpStatus.unauthorized ||
        statusCode == HttpStatus.forbidden) {
      throw const UnauthorizedException();
    }
    if (statusCode >= 400) {
      throw ServerException(message: body, statusCode: statusCode);
    }
  }

  Map<String, dynamic> _decodeObject(String body) {
    try {
      return jsonDecode(body) as Map<String, dynamic>;
    } on FormatException catch (error) {
      throw ParsingException(error.message);
    } on TypeError {
      throw const ParsingException('Expected a JSON object');
    }
  }
}
