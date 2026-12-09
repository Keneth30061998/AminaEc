import 'dart:convert';
import 'dart:io';

import 'package:amina_ec/src/environment/environment.dart';
import 'package:amina_ec/src/models/coach.dart';
import 'package:amina_ec/src/models/schedule.dart';
import 'package:amina_ec/src/models/user.dart';
import 'package:amina_ec/src/utils/multipart_result.dart';
import 'package:flutter/foundation.dart';
import 'package:get/get.dart';
import 'package:get_storage/get_storage.dart';
import 'package:http/http.dart' as http;
import 'package:path/path.dart';

class CoachProvider extends GetConnect {
  User userSession = User.fromJson(GetStorage().read('user') ?? {});
  String url = '${Environment.API_URL}api/coachs';

  // Registrar un coach con imagen y horarios.
  Future<Stream<String>> registerCoach({
    required User user,
    required Coach coach,
    required List<Schedule> schedule,
    required File image,
  }) async {
    final uri = Uri.parse(
      '${Environment.API_URL_OLD}/api/coachs/createWithImage',
    );

    final request = http.MultipartRequest('POST', uri);
    request.headers['Authorization'] = userSession.session_token ?? '';

    request.fields['user'] = jsonEncode(user.toJson());
    request.fields['coach'] = jsonEncode(coach.toJson());
    request.fields['schedule'] = jsonEncode(
      schedule.map((item) => item.toJson()).toList(),
    );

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

  // Listar todos los coaches.
  Future<List<Coach>> getAll() async {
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
      return await compute(_parseCoaches, response.body);
    } catch (_) {
      return [];
    }
  }

  // Parsear los coaches en segundo plano.
  static List<Coach> _parseCoaches(dynamic responseBody) {
    Map<String, dynamic> body;

    try {
      if (responseBody is Map<String, dynamic>) {
        body = responseBody;
      } else if (responseBody is String) {
        body = jsonDecode(responseBody);
      } else {
        body = {};
      }
    } catch (_) {
      return [];
    }

    final List<dynamic> list = body['data'] ?? [];
    return Coach.fromJsonList(list);
  }

  // Eliminar un coach.
  Future<http.Response> deleteCoach(String id) async {
    return http.delete(
      Uri.parse('$url/delete/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
    );
  }

  // Actualizar datos y horarios de un coach sin cambiar su imagen.
  Future<http.Response> updateWithoutImage({
    required User user,
    required Coach coach,
    required List<Schedule> schedules,
  }) async {
    final body = {
      'user': user.toJson(),
      'coach': coach.toJson(),
      'schedule': schedules.map((item) => item.toJson()).toList(),
    };

    return http.put(
      Uri.parse('$url/updateWithoutImage'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
      body: jsonEncode(body),
    );
  }

  // Actualizar un coach con imagen y horarios.
  Future<Stream<String>> updateWithImage({
    required User user,
    required Coach coach,
    required List<Schedule> schedules,
    required File image,
  }) async {
    final uri = Uri.parse(
      '${Environment.API_URL_OLD}/api/coachs/updateWithImage',
    );

    final request = http.MultipartRequest('PUT', uri);
    request.headers['Authorization'] = userSession.session_token ?? '';

    request.fields['user'] = jsonEncode(user.toJson());
    request.fields['coach'] = jsonEncode(coach.toJson());
    request.fields['schedule'] = jsonEncode(
      schedules.map((item) => item.toJson()).toList(),
    );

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

  // Actualizar solo los horarios.
  Future<http.Response> updateSchedule(
      String coachId,
      List<Schedule> schedules,
      ) async {
    final body = {
      'id_user': coachId,
      'schedule': schedules.map((item) => item.toJson()).toList(),
    };

    return http.put(
      Uri.parse('$url/updateSchedule'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
      body: jsonEncode(body),
    );
  }

  // Cambiar el estado de un coach.
  Future<http.Response> setState(String id, int state) async {
    return http.put(
      Uri.parse('$url/setState/$id'),
      headers: {
        'Content-Type': 'application/json',
        'Authorization': userSession.session_token ?? '',
      },
      body: jsonEncode({'state': state}),
    );
  }
}