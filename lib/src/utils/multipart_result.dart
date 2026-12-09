import 'dart:convert';
import 'dart:io';

import 'package:http/http.dart' as http;

/// Lee una respuesta multipart completa y devuelve un único evento de texto.
///
/// La petición solo se considera exitosa cuando el servidor devuelve
/// un estado HTTP 2xx y un objeto JSON con success: true.
Future<Stream<String>> confirmMultipartResult(
    http.StreamedResponse response,
    ) async {
  final statusCode = response.statusCode;
  final bytes = await response.stream.toBytes();

  late final String body;
  Object? decoded;

  try {
    body = utf8.decode(bytes);
    decoded = jsonDecode(body);
  } on FormatException {
    throw HttpException(
      'El servidor devolvió una respuesta vacía o un JSON inválido '
          '(HTTP $statusCode).',
    );
  }

  if (decoded is! Map<String, dynamic>) {
    throw HttpException(
      'El servidor devolvió un formato de respuesta inesperado '
          '(HTTP $statusCode).',
    );
  }

  final httpSuccess = statusCode >= 200 && statusCode < 300;

  if (!httpSuccess || decoded['success'] != true) {
    final message = decoded['message'];

    if (message is String && message.trim().isNotEmpty) {
      throw HttpException(message.trim());
    }

    throw HttpException(
      'El servidor no confirmó la operación (HTTP $statusCode).',
    );
  }

  return Stream<String>.value(body);
}