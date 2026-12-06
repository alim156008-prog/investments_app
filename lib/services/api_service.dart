import '../config.dart';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/investment.dart';

class ApiService {

  static const Map<String, String> _headers = {
  'Content-Type': 'application/json',
  'ngrok-skip-browser-warning': 'true',
  'x-api-key': Config.apiKey,
};

Uri _uri([String path = '']) => Uri.parse('${Config.baseUrl}/api/investments$path');

  void _check(http.Response r) {
    if (r.statusCode >= 400) {
      String msg = 'Ошибка сервера (${r.statusCode})';
      try {
        msg = jsonDecode(r.body)['error'] ?? msg;
      } catch (_) {}
      throw Exception(msg);
    }
  }

  Future<List<Investment>> getAll() async {
    final r = await http.get(_uri(), headers: _headers).timeout(const Duration(seconds: 15));
    _check(r);
    final list = jsonDecode(utf8.decode(r.bodyBytes)) as List;
    return list.map((e) => Investment.fromJson(e)).toList();
  }

  Future<void> create(Investment i) async {
    final r = await http.post(_uri(), headers: _headers, body: jsonEncode(i.toJson()));
    _check(r);
  }

  Future<void> update(Investment i) async {
    final r = await http.put(_uri('/${i.id}'), headers: _headers, body: jsonEncode(i.toJson()));
    _check(r);
  }

  Future<void> delete(int id) async {
    final r = await http.delete(_uri('/$id'), headers: _headers);
    _check(r);
  }
}
