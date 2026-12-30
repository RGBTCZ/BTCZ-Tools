import '../api/getbtcz_client.dart';
import '../api/insight_client.dart';
import '../api/market_client.dart';
import '../api/miningcore_client.dart';
import '../api/nomp_client.dart';
import '../api/zpool_client.dart';
import '../config/config.dart';
import 'cache.dart';
import 'format.dart';
import 'models.dart';

class DataLayer {
  final insight = InsightClient(kInsightPrimary);
  final getbtcz = GetbtczClient(kGetbtczBase);
  final market = MarketClient();
  final nomp = NompClient();
  final zpool = ZpoolClient();
  final miningcore = MiningcoreClient();
  final _cache = TtlCache();

  Future<T> _cached<T>(String key, int ttl, Future<T> Function() fetch) async {
    final c = _cache.get(key);
    if (c != null) return c as T;
    final v = await fetch();
    _cache.set(key, v, ttl);
    return v;
  }

  void clearCache() => _cache.clear();

  Future<NetworkStats> networkStats() =>
      _cached('network', kTtlNetwork, () async {
        final info = await insight.getInfo();
        final height = asInt(info['blocks']);
        final diff = asDouble(info['difficulty']);
        return NetworkStats(
          height: height,
          difficulty: diff,
          reportedHashps: asDouble(info['networkhashps']),
          computedHashps: computeNethash(diff, kBlockTimeTarget),
          blockTime: kBlockTimeTarget,
          blockReward: blockReward(height),
          minerReward: minerReward(height),
          connections: asInt(info['connections']),
          source: 'btcz.rocks',
        );
      });

  Future<MarketData> marketData() =>
      _cached('market', kTtlMarket, () => market.getPrice());

  Future<List<Txn>> addressTxns(String address, {int maxDays = 30}) {
    final key = 'txs:$address:$maxDays';
    return _cached(key, kTtlAddressTxs, () async {
      final cutoff =
          DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000 - maxDays * 86400;
      final out = <Txn>[];
      int offset = 0;
      while (true) {
        final raw = await getbtcz.getAddressTxs(address,
            limit: kLimitFull, offset: offset);
        for (final tx in raw) {
          final value = asDouble(tx['value']);
          final time = asInt(tx['time']);
          out.add(Txn(
            txid: '${tx['txid'] ?? ''}',
            time: time,
            value: value,
            isMining: value > kMiningThreshold,
          ));
        }
        if (raw.length < kLimitFull) break;
        final oldest = out.isNotEmpty ? out.last.time : 0;
        if (oldest != 0 && oldest < cutoff) break;
        offset += kLimitFull;
        if (offset > 1000) break;
      }
      return out;
    });
  }

  // Gains de mining sur une fenetre (jours) pour une adresse.
  Future<double> minedInWindow(String address, int days) async {
    final txs = await addressTxns(address, maxDays: days);
    final now = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    final cutoff = now - days * 86400;
    double total = 0;
    for (final tx in txs) {
      if (tx.isMining && tx.time >= cutoff) total += tx.value;
    }
    return total;
  }

  Future<double> addressReceived(String address) async {
    final d = await getbtcz.getAddress(address);
    return asDouble(d['totalReceived']);
  }

  Future<PoolWorker?> workerStats(String poolName, String address) async {
    final pool = poolByName(poolName);
    if (pool == null) return null;
    final key = 'worker:$poolName:$address';
    final cached = _cache.get(key);
    if (cached != null) return cached as PoolWorker;
    PoolWorker worker;
    try {
      if (pool.apiBase != null) {
        worker = await nomp.getWorker(pool.apiBase!, address);
      } else if (pool.apiWallet != null) {
        worker = await zpool.getWorker(pool.apiWallet!, address);
      } else if (pool.apiMiningcore != null) {
        worker =
            await miningcore.getMiner(pool.apiMiningcore!, address, solo: pool.isSolo);
      } else {
        return null;
      }
    } catch (_) {
      worker = PoolWorker(miner: address, ok: false);
    }
    _cache.set(key, worker, kTtlWorker);
    return worker;
  }

  Future<PoolLive> poolLive(Pool pool) async {
    try {
      if (pool.apiBase != null) {
        return await nomp.getBtcz(pool.apiBase!, pool.name);
      } else if (pool.apiCurrencies != null) {
        return await zpool.getBtcz(pool.apiCurrencies!, pool.name);
      } else if (pool.apiMiningcore != null) {
        return await miningcore.getBtcz(pool.apiMiningcore!, pool.name);
      }
    } catch (_) {}
    return PoolLive(name: pool.name, ok: false);
  }

  Future<List<PoolLive>> poolsLive() async {
    final c = _cache.get('pools_live');
    if (c != null) return c as List<PoolLive>;
    final results = await Future.wait(kActivePools.map((p) => poolLive(p)));
    _cache.set('pools_live', results, kTtlPools);
    return results;
  }

  // Charge tous les rigs demandes + calcule les totaux.
  Future<RigsBundle> loadRigs(List<Map<String, String>> rigs) async {
    final results = <RigResult>[];
    double h = 0, bal = 0, imm = 0, paid = 0;
    int workers = 0;
    for (final rig in rigs) {
      final address = rig['address'] ?? '';
      final pool = rig['pool'] ?? '';
      final w = await workerStats(pool, address) ??
          PoolWorker(miner: address, ok: false);
      results.add(RigResult(address, pool, w));
      if (w.ok) {
        h += w.hashps;
        bal += w.balance;
        imm += w.immature;
        paid += w.paid;
        workers += w.workers;
      }
    }
    return RigsBundle(results, h, bal, imm, paid, workers);
  }
}
