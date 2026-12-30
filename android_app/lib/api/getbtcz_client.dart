import '../core/http.dart';

class GetbtczClient {
  final String baseUrl;
  GetbtczClient(String base) : baseUrl = _strip(base);
  static String _strip(String s) => s.endsWith('/') ? s.substring(0, s.length - 1) : s;

  Future<Map<String, dynamic>> getAddress(String address) async {
    final data = await httpGetJson('$baseUrl/addresses/$address');
    return data is Map ? Map<String, dynamic>.from(data) : <String, dynamic>{};
  }

  Future<List<dynamic>> getAddressTxs(String address,
      {int limit = 200, int offset = 0}) async {
    final data = await httpGetJson('$baseUrl/addresses/$address/transactions',
        params: {'limit': limit, 'offset': offset});
    final txs = (data is Map) ? data['transactions'] : null;
    return txs is List ? txs : <dynamic>[];
  }
}
