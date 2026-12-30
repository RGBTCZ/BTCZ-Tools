import 'dart:async';
import 'dart:convert';
import 'package:http/http.dart' as http;
import '../config/config.dart';

class NetworkError implements Exception {
  final String message;
  NetworkError(this.message);
  @override
  String toString() => message;
}

Future<dynamic> httpGetJson(String url,
    {Map<String, dynamic>? params, int timeout = kHttpTimeout}) async {
  var uri = Uri.parse(url);
  if (params != null && params.isNotEmpty) {
    final merged = <String, String>{};
    uri.queryParameters.forEach((k, v) => merged[k] = v);
    params.forEach((k, v) => merged[k] = v.toString());
    uri = uri.replace(queryParameters: merged);
  }
  try {
    final resp = await http
        .get(uri, headers: {'Accept': 'application/json'})
        .timeout(Duration(seconds: timeout));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkError('HTTP ${resp.statusCode}');
    }
    return jsonDecode(resp.body);
  } on TimeoutException {
    throw NetworkError('Timeout');
  } on NetworkError {
    rethrow;
  } catch (e) {
    throw NetworkError(e.toString());
  }
}

// Variante pour l'endpoint z-nomp worker_stats?<address> (requete sans cle).
Future<dynamic> httpGetJsonRaw(String url, {int timeout = kHttpTimeout}) async {
  try {
    final resp = await http
        .get(Uri.parse(url), headers: {'Accept': 'application/json'})
        .timeout(Duration(seconds: timeout));
    if (resp.statusCode < 200 || resp.statusCode >= 300) {
      throw NetworkError('HTTP ${resp.statusCode}');
    }
    return jsonDecode(resp.body);
  } on TimeoutException {
    throw NetworkError('Timeout');
  } on NetworkError {
    rethrow;
  } catch (e) {
    throw NetworkError(e.toString());
  }
}
