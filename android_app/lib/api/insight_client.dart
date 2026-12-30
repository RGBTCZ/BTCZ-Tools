import '../core/http.dart';

class InsightClient {
  final String baseUrl;
  InsightClient(String base) : baseUrl = _strip(base);
  static String _strip(String s) => s.endsWith('/') ? s.substring(0, s.length - 1) : s;

  Future<Map<String, dynamic>> getInfo() async {
    final data = await httpGetJson('$baseUrl/status', params: {'q': 'getInfo'});
    final info = (data is Map) ? data['info'] : null;
    return (info is Map) ? Map<String, dynamic>.from(info) : <String, dynamic>{};
  }

  Future<List<dynamic>> getBlocks({int limit = 10}) async {
    final data = await httpGetJson('$baseUrl/blocks', params: {'limit': limit});
    final blocks = (data is Map) ? data['blocks'] : null;
    return blocks is List ? blocks : <dynamic>[];
  }
}
