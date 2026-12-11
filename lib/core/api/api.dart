import '../language.dart';
import 'dart:async';
import 'dart:convert';
import 'dart:developer' as dev;
import 'dart:io';
import 'package:http/http.dart' as http;

sealed class ApiError implements Exception {
  const ApiError();
  String get message => switch (this) {
        OfflineError() => tr('Байланыс жоқ. Интернетті тексеріп, қайтала.'),
        SessionError() => tr('Сессия аяқталды. Қайта кір.'),
        GoneError() => tr('Жазба өшірілген. Артқа орал.'),
        ServerError(:final status) =>
          tr('Сервер қатесі ({0}). Қайталап көр.', [status]),
        DataError() => tr('Серверден жарамсыз дерек келді.'),
        InputError(:final detail) => detail,
      };
}

class OfflineError extends ApiError {
  const OfflineError();
}

class SessionError extends ApiError {
  const SessionError();
}

class GoneError extends ApiError {
  const GoneError();
}

class ServerError extends ApiError {
  const ServerError(this.status);
  final int status;
}

class DataError extends ApiError {
  const DataError();
}

class InputError extends ApiError {
  const InputError(this.detail);
  final String detail;
}

class Api {
  Api(this.client);
  factory Api.live() => Api(http.Client());
  final http.Client client;
  String? token;
  Future<void> Function()? onExpired;
  Future<dynamic> call(Uri uri,
      {String method = 'GET',
      Map<String, dynamic>? body,
      bool authenticated = false}) async {
    final requestToken = token;
    try {
      final req = http.Request(method, uri)
        ..headers['Accept'] = 'application/json';
      if (authenticated)
        req.headers['Authorization'] = 'Bearer ${requestToken ?? ''}';
      if (body != null) {
        req.headers['Content-Type'] = 'application/json';
        req.body = jsonEncode(body);
      }
      final res = await client
          .send(req)
          .then(http.Response.fromStream)
          .timeout(const Duration(seconds: 10));
      if (res.statusCode == 401) {
        if (authenticated && requestToken != null && requestToken == token) {
          await onExpired?.call();
        }
        throw const SessionError();
      }
      if (res.statusCode == 404) throw const GoneError();
      if (res.statusCode >= 500 || res.statusCode == 429)
        throw ServerError(res.statusCode);
      if (res.statusCode >= 400)
        throw InputError(tr('Сұраныс қабылданбады ({0}).', [res.statusCode]));
      if (res.bodyBytes.isEmpty) return null;
      return jsonDecode(utf8.decode(res.bodyBytes));
    } on SocketException {
      throw const OfflineError();
    } on http.ClientException {
      throw const OfflineError();
    } on TimeoutException {
      throw const OfflineError();
    } on FormatException catch (e) {
      dev.log('JSON: $e', name: 'secretframe.api');
      throw const DataError();
    }
  }
}
