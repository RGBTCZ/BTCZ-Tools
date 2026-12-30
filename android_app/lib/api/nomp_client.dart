import '../config/config.dart';
import '../core/format.dart';
import '../core/http.dart';
import '../core/models.dart';

class NompClient {
  Future<PoolLive> getBtcz(String apiBase, String name, {int timeout = 6}) async {
    final base = _strip(apiBase);
    final data = await httpGetJson('$base/stats', timeout: timeout);
    final pools = (data is Map && data['pools'] is Map) ? data['pools'] : {};
    final pool = pools['bitcoinz'] ?? pools['BitcoinZ'];
    if (pool is! Map) return PoolLive(name: name, ok: false);
    final blocks = (pool['blocks'] is Map) ? pool['blocks'] : {};
    return PoolLive(
      name: name,
      hashps: parseHashrateString('${pool['hashrateString'] ?? ''}'),
      minerCount: asInt(pool['minerCount']),
      workerCount: asInt(pool['workerCount']),
      blocksConfirmed: asInt(blocks['confirmed']),
      blocksPending: asInt(blocks['pending']),
      fee: _fee(pool['poolFees']),
      ok: true,
    );
  }

  Future<PoolWorker> getWorker(String apiBase, String address,
      {int timeout = 8}) async {
    final url = '${_strip(apiBase)}/worker_stats?$address';
    final data = await httpGetJsonRaw(url, timeout: timeout);
    if (data is! Map || data['miner'] == null) {
      return PoolWorker(miner: address, ok: false);
    }
    final workers = (data['workers'] is Map) ? data['workers'] as Map : {};
    final totalHash = asDouble(data['totalHash']);
    return PoolWorker(
      miner: '${data['miner'] ?? address}',
      hashps: totalHash / kNompHashDivisor,
      totalHash: totalHash,
      totalShares: asDouble(data['totalShares']),
      networkSols: asDouble(data['networkSols']),
      immature: asDouble(data['immature']),
      balance: asDouble(data['balance']),
      paid: asDouble(data['paid']),
      workers: workers.length,
      ok: true,
    );
  }

  double? _fee(dynamic raw) {
    if (raw == null) return null;
    if (raw is Map) {
      double sum = 0;
      bool any = false;
      raw.forEach((k, v) {
        if (v is num) {
          sum += v.toDouble();
          any = true;
        }
      });
      return any ? sum : null;
    }
    if (raw is num) return raw.toDouble();
    return double.tryParse(raw.toString());
  }

  static String _strip(String s) =>
      s.endsWith('/') ? s.substring(0, s.length - 1) : s;
}
