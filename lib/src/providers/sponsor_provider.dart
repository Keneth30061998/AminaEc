import 'dart:convert';
import 'dart:io';

import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';

import '../environment/environment.dart';
import '../models/sponsor.dart';
import '../models/user.dart';
import '../utils/multipart_result.dart';

class SponsorProvider extends GetConnect {
  User userSession = User.fromJson(GetStorage().read('user') ?? {});

  String _buildBaseUrl(String path) {
    final base = Environment.API_URL ?? '';

    if (base.endsWith('/')) {
      return '$base$path';
    }

    return '$base/$path';
  }

  String get _baseSponsorsUrl => _buildBaseUrl('api/sponsors');

  // Listar todos los sponsors.
  Future<List<Sponsor>> getAll() async {
    final response = await get(
      '$_baseSponsorsUrl/getAll',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );

    if (response.statusCode == 401) {
      return [];
    }

    try {
      final List<dynamic> list = response.body['data'] ?? [];
      return Sponsor.fromJsonList(list);
    } catch (_) {
      return [];
    }
  }

  // Listar sponsors por público: student, coach o both.
  Future<List<Sponsor>> getAllByTarget(String targetRole) async {
    final uri = Uri.parse('$_baseSponsorsUrl/getAll').replace(
      queryParameters: {'target': targetRole},
    );

    final response = await get(
      uri.toString(),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );

    if (response.statusCode == 401) {
      return [];
    }

    try {
      final List<dynamic> list = response.body['data'] ?? [];
      return Sponsor.fromJsonList(list);
    } catch (_) {
      return [];
    }
  }

  // Registrar un sponsor con imagen.
  Future<Stream<String>> createWithImage(Sponsor sponsor, File image) async {
    final uri = Uri.parse('$_baseSponsorsUrl/createWithImage');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = userSession.session_token ?? '';
    request.fields['sponsor'] = jsonEncode(sponsor.toJson());

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        image.path,
        filename: basename(image.path),
      ),
    );

    final response = await request.send();
    return confirmMultipartResult(response);
  }

  // Actualizar un sponsor con imagen.
  Future<Stream<String>> updateWithImage(Sponsor sponsor, File image) async {
    final uri = Uri.parse('$_baseSponsorsUrl/updateWithImage');
    final request = http.MultipartRequest('PUT', uri);

    request.headers['Authorization'] = userSession.session_token ?? '';
    request.fields['sponsor'] = jsonEncode(sponsor.toJson());

    request.files.add(
      await http.MultipartFile.fromPath(
        'image',
        image.path,
        filename: basename(image.path),
      ),
    );

    final response = await request.send();
    return confirmMultipartResult(response);
  }

  // Actualizar un sponsor sin imagen.
  Future<http.Response> updateWithoutImage(Sponsor sponsor) async {
    return http.put(
      Uri.parse('$_baseSponsorsUrl/update'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
      body: jsonEncode(sponsor.toJson()),
    );
  }

  // Eliminar un sponsor.
  Future<http.Response> deleteSponsor(String id) async {
    return http.delete(
      Uri.parse('$_baseSponsorsUrl/delete/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );
  }
}