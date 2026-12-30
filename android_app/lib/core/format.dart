import 'package:intl/intl.dart';
import '../config/config.dart';

double asDouble(dynamic v) {
  if (v == null) return 0.0;
  if (v is num) return v.toDouble();
  return double.tryParse(v.toString()) ?? 0.0;
}

int asInt(dynamic v) {
  if (v == null) return 0;
  if (v is num) return v.toInt();
  return int.tryParse(v.toString()) ?? 0;
}

double blockReward(int height) {
  final halvings = height ~/ kHalvingInterval;
  return kInitialReward / (1 << halvings);
}

double minerReward(int height) => blockReward(height) * kMinerRewardRatio;

double circulatingSupply(int height) {
  if (height <= 0) return 0.0;
  double total = 0;
  int era = 0;
  int remaining = height;
  while (remaining > 0) {
    final blocks = remaining < kHalvingInterval ? remaining : kHalvingInterval;
    total += blocks * (kInitialReward / (1 << era));
    remaining -= blocks;
    era += 1;
  }
  return total;
}

double computeNethash(double difficulty, int blockTime) {
  if (blockTime <= 0) return 0.0;
  return difficulty * kEquihashConstant / blockTime;
}

String _pattern(int decimals) =>
    decimals <= 0 ? '#,##0' : '#,##0.${'0' * decimals}';

String formatBtcz(double value, [int decimals = 8]) =>
    NumberFormat(_pattern(decimals), 'en_US').format(value);

String formatFiat(double value, {String symbol = '\u20AC', int decimals = 2}) =>
    '${formatBtcz(value, decimals)} $symbol';

double parseHashrateString(String text) {
  try {
    final parts = text.trim().split(RegExp(r'\s+'));
    final value = double.parse(parts[0]);
    final unit = parts.length > 1 ? parts[1] : 'Sol/s';
    return value * (kSolUnits[unit] ?? 1);
  } catch (_) {
    return 0.0;
  }
}

String formatHashrate(double sps) {
  const units = ['Sol/s', 'KSol/s', 'MSol/s', 'GSol/s', 'TSol/s'];
  double v = sps;
  int i = 0;
  while (v >= 1000 && i < units.length - 1) {
    v /= 1000;
    i += 1;
  }
  return '${v.toStringAsFixed(2)} ${units[i]}';
}

String humanAge(int ts) {
  final now = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
  int delta = now - ts;
  if (delta < 0) delta = 0;
  if (delta < 60) return '${delta} s';
  if (delta < 3600) return '${delta ~/ 60} min';
  if (delta < 86400) return '${delta ~/ 3600} h';
  return '${delta ~/ 86400} j';
}

String shortAddr(String addr) {
  if (addr.length <= 16) return addr;
  return '${addr.substring(0, 8)}\u2026${addr.substring(addr.length - 6)}';
}

double parseNum(String raw, [double fallback = 0]) {
  final cleaned = raw.replaceAll(',', '.').trim();
  if (cleaned.isEmpty) return fallback;
  return double.tryParse(cleaned) ?? fallback;
}
