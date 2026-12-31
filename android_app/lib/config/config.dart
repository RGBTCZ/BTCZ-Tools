// Endpoints & constantes - portage fidele du desktop (config/config.py).

const String kInsightPrimary = 'https://explorer.btcz.rocks/api';
const String kGetbtczBase = 'https://explorer.getbtcz.com/api';
const String kCoingeckoPrice = 'https://api.coingecko.com/api/v3/simple/price';
const String kCoingeckoCoin = 'https://api.coingecko.com/api/v3/coins/bitcoinz';
const String kCoingeckoId = 'bitcoinz';

const int kHttpTimeout = 15;

const int kTtlNetwork = 60;
const int kTtlMarket = 120;
const int kTtlAddress = 60;
const int kTtlAddressTxs = 60;
const int kTtlPools = 300;
const int kTtlWorker = 45;

const int kHalvingInterval = 840000;
const double kInitialReward = 12500;
const int kBlockTimeTarget = 150;
const double kMinerRewardRatio = 0.8;
const int kEquihashConstant = 8192; // 2^13

const double kMiningThreshold = 20;
const int kLimitRecent = 200;
const int kLimitFull = 100;
const int kPoolWindow = 100;
const double kNompHashDivisor = 500000;

const Map<String, double> kSolUnits = {
  'Sol/s': 1,
  'KSol/s': 1000,
  'MSol/s': 1000000,
  'GSol/s': 1000000000,
};

const String kAppName = 'BTCZ Tools';
const String kAppVersion = '1.1.0';
const String kGithubRepo = 'RGBTCZ/BTCZ-Tools';
const String kGithubApiLatest =
    'https://api.github.com/repos/RGBTCZ/BTCZ-Tools/releases/latest';
const String kGithubReleases =
    'https://github.com/RGBTCZ/BTCZ-Tools/releases/latest';

class Pool {
  final String name;
  final String url;
  final String scheme;
  final String? apiBase;
  final String? apiCurrencies;
  final String? apiWallet;
  final String? apiMiningcore;
  final double? fee;
  final double? minPay;
  final bool active;
  final List<String> tags;

  const Pool({
    required this.name,
    required this.url,
    this.scheme = '',
    this.apiBase,
    this.apiCurrencies,
    this.apiWallet,
    this.apiMiningcore,
    this.fee,
    this.minPay,
    this.active = false,
    this.tags = const [],
  });

  bool get isSolo {
    final s = scheme.toUpperCase();
    return s.contains('SOLO') && !s.contains('PPLNS');
  }

  bool get hasWorkerApi =>
      apiBase != null || apiWallet != null || apiMiningcore != null;
}

const List<Pool> kPools = [
  Pool(
      name: 'zpool.ca',
      url: 'https://zpool.ca',
      apiCurrencies: 'https://www.zpool.ca/api/currencies',
      apiWallet: 'https://www.zpool.ca/api/walletEX',
      fee: 1.0,
      scheme: 'PROP',
      minPay: 10,
      active: true,
      tags: ['zpool']),
  Pool(
      name: 'SW Groupe',
      url: 'https://swgroupe.fr',
      apiBase: 'https://swgroupe.fr/api',
      fee: 0.5,
      scheme: 'PPLNS',
      active: true,
      tags: ['swgroupe', 'swgroup']),
  Pool(
      name: 'Dark Fiber Mines',
      url: 'https://btcz.darkfibermines.com',
      apiBase: 'https://btcz.darkfibermines.com/api',
      fee: 1.0,
      scheme: 'PROP / SOLO',
      active: true,
      tags: ['darkfiber', 'dfm']),
  Pool(
      name: 'Pooly',
      url: 'https://pooly.ca',
      apiMiningcore: 'https://pooly.ca/api/pools/bitcoinz',
      fee: 1.5,
      scheme: 'PPLNS',
      minPay: 1,
      active: true,
      tags: ['pooly']),
  Pool(
      name: 'Miners Haven',
      url: 'https://theminershaven.org',
      apiMiningcore: 'https://theminershaven.org/api/pools/btcz-pplns',
      fee: 1.0,
      scheme: 'PPLNS',
      minPay: 1000,
      active: true,
      tags: ['minershaven', 'theminershaven']),
  Pool(
      name: 'Miners Haven (solo)',
      url: 'https://theminershaven.org',
      apiMiningcore: 'https://theminershaven.org/api/pools/btcz-solo',
      fee: 1.0,
      scheme: 'SOLO',
      minPay: 1000,
      active: true,
      tags: ['minershaven-solo']),
  Pool(
      name: 'VeinPool',
      url: 'https://veinpool.fr',
      apiMiningcore: 'https://veinpool.fr/api/pools/btcz1',
      fee: 1.0,
      scheme: 'PPLNS',
      minPay: 50,
      active: true,
      tags: ['veinpool']),
  Pool(
      name: 'VeinPool (solo)',
      url: 'https://veinpool.fr',
      apiMiningcore: 'https://veinpool.fr/api/pools/btczsolo',
      fee: 1.0,
      scheme: 'SOLO',
      minPay: 50,
      active: true,
      tags: ['veinpool-solo']),
];

List<Pool> get kActivePools => kPools.where((p) => p.active).toList();
List<Pool> get kWorkerPools =>
    kPools.where((p) => p.active && p.hasWorkerApi).toList();

Pool? poolByName(String name) {
  for (final p in kPools) {
    if (p.name == name) return p;
  }
  return null;
}

class GpuPreset {
  final String name;
  final double sols;
  final double watts;
  const GpuPreset(this.name, this.sols, this.watts);
}

const List<GpuPreset> kGpuPresets = [
  GpuPreset('NVIDIA GTX 1050 Ti', 12, 70),
  GpuPreset('NVIDIA GTX 1060 6GB', 22, 90),
  GpuPreset('NVIDIA GTX 1070', 55, 120),
  GpuPreset('NVIDIA GTX 1070 Ti', 65, 135),
  GpuPreset('NVIDIA GTX 1080', 62, 130),
  GpuPreset('NVIDIA GTX 1080 Ti', 82, 190),
  GpuPreset('NVIDIA GTX 1650', 14, 75),
  GpuPreset('NVIDIA GTX 1660', 26, 85),
  GpuPreset('NVIDIA GTX 1660 Super', 30, 100),
  GpuPreset('NVIDIA GTX 1660 Ti', 32, 100),
  GpuPreset('NVIDIA RTX 2060', 51, 130),
  GpuPreset('NVIDIA RTX 2060 Super', 55, 140),
  GpuPreset('NVIDIA RTX 2070', 66, 140),
  GpuPreset('NVIDIA RTX 2070 Super', 75, 150),
  GpuPreset('NVIDIA RTX 2080', 80, 160),
  GpuPreset('NVIDIA RTX 2080 Super', 88, 165),
  GpuPreset('NVIDIA RTX 2080 Ti', 123, 220),
  GpuPreset('NVIDIA RTX 3050', 40, 90),
  GpuPreset('NVIDIA RTX 3060', 60, 115),
  GpuPreset('NVIDIA RTX 3060 Ti', 98, 130),
  GpuPreset('NVIDIA RTX 3070', 110, 130),
  GpuPreset('NVIDIA RTX 3070 Ti', 125, 220),
  GpuPreset('NVIDIA RTX 3080', 152, 220),
  GpuPreset('NVIDIA RTX 3080 Ti', 155, 290),
  GpuPreset('NVIDIA RTX 3090', 156, 290),
  GpuPreset('NVIDIA RTX 3090 Ti', 165, 350),
  GpuPreset('NVIDIA RTX 4060', 70, 100),
  GpuPreset('NVIDIA RTX 4060 Ti', 95, 130),
  GpuPreset('NVIDIA RTX 4070', 110, 130),
  GpuPreset('NVIDIA RTX 4070 Ti', 142, 200),
  GpuPreset('NVIDIA RTX 4080', 165, 250),
  GpuPreset('NVIDIA RTX 4090', 210, 330),
  GpuPreset('AMD RX 570 8GB', 24, 110),
  GpuPreset('AMD RX 580 8GB', 27, 115),
  GpuPreset('AMD RX 590', 30, 130),
  GpuPreset('AMD RX 5600 XT', 42, 120),
  GpuPreset('AMD RX 5700', 46, 140),
  GpuPreset('AMD RX 5700 XT', 48, 150),
  GpuPreset('AMD RX 6600', 41, 80),
  GpuPreset('AMD RX 6600 XT', 42, 90),
  GpuPreset('AMD RX 6700 XT', 64, 130),
  GpuPreset('AMD RX 6800', 110, 160),
  GpuPreset('AMD RX 6800 XT', 110, 200),
  GpuPreset('AMD RX 6900 XT', 115, 230),
  GpuPreset('AMD RX 7600', 45, 90),
  GpuPreset('AMD RX 7700 XT', 90, 180),
  GpuPreset('AMD RX 7800 XT', 105, 230),
  GpuPreset('AMD RX 7900 XT', 150, 280),
  GpuPreset('AMD RX 7900 XTX', 176, 320),
  GpuPreset('AMD Radeon Vega 56', 38, 180),
  GpuPreset('AMD Radeon Vega 64', 43, 200),
  GpuPreset('AMD Radeon VII', 75, 230),
];
