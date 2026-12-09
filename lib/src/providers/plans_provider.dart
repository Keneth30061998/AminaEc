import 'dart:convert';
import 'dart:io';

import 'package:amina_ec/src/environment/environment.dart';
import 'package:amina_ec/src/models/user.dart';
import 'package:amina_ec/src/utils/multipart_result.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';

import '../models/plan.dart';

class PlanProvider extends GetConnect {
  User userSession = User.fromJson(GetStorage().read('user') ?? {});
  String url = '${Environment.API_URL}api/plans';

  // Registrar un plan con imagen.
  Future<Stream<String>> createWithImage(Plan plan, File image) async {
    final uri = Uri.parse('$url/registerWithImage');
    final request = http.MultipartRequest('POST', uri);

    request.headers['Authorization'] = userSession.session_token ?? '';
    request.fields['plan'] = jsonEncode(plan.toJson());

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

  // Listar todos los planes.
  Future<List<Plan>> getAll() async {
    final response = await get(
      '$url/getAll',
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );

    if (response.statusCode == 401) {
      return [];
    }

    try {
      return await compute(_parsePlans, response.body);
    } catch (_) {
      return [];
    }
  }

  // Parsear los planes en segundo plano.
  static List<Plan> _parsePlans(dynamic responseBody) {
    Map<String, dynamic> body;

    if (responseBody is Map<String, dynamic>) {
      body = responseBody;
    } else if (responseBody is String) {
      body = jsonDecode(responseBody);
    } else {
      body = {};
    }

    final List<dynamic> list = body['data'] ?? [];
    return Plan.fromJsonList(list);
  }

  // Eliminar un plan.
  Future<http.Response> deletePlan(String id) async {
    return http.delete(
      Uri.parse('$url/delete/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );
  }

  // Actualizar un plan con imagen.
  Future<Stream<String>> updateWithImage(Plan plan, File image) async {
    final uri = Uri.parse(
      '${Environment.API_URL_OLD}/api/plans/updateWithImage',
    );

    final request = http.MultipartRequest('PUT', uri);
    request.headers['Authorization'] = userSession.session_token ?? '';
    request.fields['plan'] = jsonEncode(plan.toJson());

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

  // Actualizar un plan sin imagen.
  Future<http.Response> updateWithoutImage(Plan plan) async {
    return http.put(
      Uri.parse('$url/update'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
      body: jsonEncode(plan.toJson()),
    );
  }
}