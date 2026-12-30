import '../core/format.dart';
import '../core/http.dart';
import '../core/models.dart';

class ZpoolClient {
  Future<PoolLive> getBtcz(String currenciesUrl, String name,
      {int timeout = 8}) async {
    final data = await httpGetJson(currenciesUrl, timeout: timeout);
    final coin = (data is Map && data['BTCZ'] is Map) ? data['BTCZ'] : null;
    if (coin is! Map) return PoolLive(name: name, ok: false);
    final workers = asInt(coin['workers']);
    return PoolLive(
      name: name,
      hashps: asDouble(coin['hashrate']),
      minerCount: workers,
      workerCount: workers,
      blocksConfirmed: asInt(coin['24h_blocks']),
      fee: asDouble(coin['fees']),
      ok: true,
    );
  }

  Future<PoolWorker> getWorker(String walletUrl, String address,
      {int timeout = 8}) async {
    final data =
        await httpGetJson(walletUrl, params: {'address': address}, timeout: timeout);
    if (data is! Map || data.isEmpty) {
      return PoolWorker(miner: address, ok: false);
    }
    final rawMiners = data['miners'];
    final miners = <Map>[];
    if (rawMiners is List) {
      for (final m in rawMiners) {
        if (m is Map) miners.add(m);
      }
    }
    final equihash = miners
        .where((m) => '${m['algo'] ?? ''}'.toLowerCase().contains('equihash144'))
        .toList();
    final active = equihash.isNotEmpty ? equihash : miners;
    final hashps =
        active.fold<double>(0, (s, m) => s + asDouble(m['accepted']));
    return PoolWorker(
      miner: address,
      hashps: hashps,
      balance: asDouble(data['balance']),
      immature: asDouble(data['unsold']),
      paid: asDouble(data['paidtotal']),
      workers: active.length,
      ok: true,
    );
  }
}
