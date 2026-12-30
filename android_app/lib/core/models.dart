class NetworkStats {
  final int height;
  final double difficulty;
  final double reportedHashps;
  final double computedHashps;
  final int blockTime;
  final double blockReward;
  final double minerReward;
  final int connections;
  final String source;

  NetworkStats({
    this.height = 0,
    this.difficulty = 0,
    this.reportedHashps = 0,
    this.computedHashps = 0,
    this.blockTime = 0,
    this.blockReward = 0,
    this.minerReward = 0,
    this.connections = 0,
    this.source = '',
  });

  double networkHashps() =>
      reportedHashps > 0 ? reportedHashps : computedHashps;
}

class MarketData {
  final double priceEur;
  final double priceUsd;
  final double change24h;
  final double marketCapEur;
  final double marketCapUsd;
  final double volume24hEur;

  MarketData({
    this.priceEur = 0,
    this.priceUsd = 0,
    this.change24h = 0,
    this.marketCapEur = 0,
    this.marketCapUsd = 0,
    this.volume24hEur = 0,
  });
}

class Txn {
  final String txid;
  final int time;
  final double value;
  final bool isMining;
  Txn({this.txid = '', this.time = 0, this.value = 0, this.isMining = false});
}

class PoolLive {
  final String name;
  final double hashps;
  final int minerCount;
  final int workerCount;
  final int blocksConfirmed;
  final int blocksPending;
  final double? fee;
  final bool ok;

  PoolLive({
    required this.name,
    this.hashps = 0,
    this.minerCount = 0,
    this.workerCount = 0,
    this.blocksConfirmed = 0,
    this.blocksPending = 0,
    this.fee,
    this.ok = false,
  });
}

class PoolWorker {
  final String miner;
  final double hashps;
  final double totalHash;
  final double totalShares;
  final double networkSols;
  final double immature;
  final bool immatureEstimated;
  final double balance;
  final double paid;
  final int workers;
  final bool ok;

  PoolWorker({
    required this.miner,
    this.hashps = 0,
    this.totalHash = 0,
    this.totalShares = 0,
    this.networkSols = 0,
    this.immature = 0,
    this.immatureEstimated = false,
    this.balance = 0,
    this.paid = 0,
    this.workers = 0,
    this.ok = false,
  });
}

// Une ligne "Mes rigs" : une adresse sur une pool, + son resultat live.
class RigResult {
  final String address;
  final String pool;
  final PoolWorker worker;
  RigResult(this.address, this.pool, this.worker);
}

class RigsBundle {
  final List<RigResult> rigs;
  final double totalHashps;
  final double totalBalance;
  final double totalImmature;
  final double totalPaid;
  final int totalWorkers;
  RigsBundle(this.rigs, this.totalHashps, this.totalBalance, this.totalImmature,
      this.totalPaid, this.totalWorkers);
}
