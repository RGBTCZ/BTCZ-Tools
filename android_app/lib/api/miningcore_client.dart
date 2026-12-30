import '../core/format.dart';
import '../core/http.dart';
import '../core/models.dart';

class MiningcoreClient {
  Future<PoolLive> getBtcz(String poolUrl, String name, {int timeout = 8}) async {
    final data = await httpGetJson(poolUrl, timeout: timeout);
    final pool = (data is Map && data['pool'] is Map) ? data['pool'] : null;
    if (pool is! Map) return PoolLive(name: name, ok: false);
    final stats = (pool['poolStats'] is Map) ? pool['poolStats'] : {};
    final miners = asInt(stats['connectedMiners']);
    var confirmed = pool['totalConfirmedBlocks'];
    confirmed ??= pool['totalBlocks'];
    return PoolLive(
      name: name,
      hashps: asDouble(stats['poolHashrate']),
      minerCount: miners,
      workerCount: miners,
      blocksConfirmed: asInt(confirmed),
      fee: asDouble(pool['poolFeePercent']),
      ok: true,
    );
  }

  Future<PoolWorker> getMiner(String poolUrl, String address,
      {bool solo = true, int timeout = 8}) async {
    final base = _strip(poolUrl);
    final data = await httpGetJson('$base/miners/$address', timeout: timeout);
    if (data is! Map) return PoolWorker(miner: address, ok: false);
    final perf = (data['performance'] is Map) ? data['performance'] : {};
    final workerMap = (perf['workers'] is Map) ? perf['workers'] as Map : {};
    double hashps = 0;
    workerMap.forEach((k, v) {
      if (v is Map) hashps += asDouble(v['hashrate']);
    });
    return PoolWorker(
      miner: address,
      hashps: hashps,
      totalShares: asDouble(data['pendingShares']),
      balance: asDouble(data['pendingBalance']),
      paid: asDouble(data['totalPaid']),
      workers: workerMap.length,
      ok: true,
    );
  }

  static String _strip(String s) =>
      s.endsWith('/') ? s.substring(0, s.length - 1) : s;
}
