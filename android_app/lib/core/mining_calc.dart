const int kSecondsPerDay = 86400;

double coinsPerDay(
    double hashrateSolps, double networkSolps, int blockTime, double minerReward) {
  if (networkSolps <= 0 || blockTime <= 0) return 0.0;
  final blocksPerDay = kSecondsPerDay / blockTime;
  return (hashrateSolps / networkSolps) * blocksPerDay * minerReward;
}

double electricityCostDay(double powerW, double elecPrice) =>
    (powerW / 1000.0) * 24.0 * elecPrice;

Map<String, double> profitability(
    double hashrateSolps,
    double powerW,
    double elecPrice,
    double poolFeePct,
    double price,
    double networkSolps,
    int blockTime,
    double minerReward) {
  final gross =
      coinsPerDay(hashrateSolps, networkSolps, blockTime, minerReward);
  final revenue = gross * price;
  final fee = revenue * (poolFeePct / 100.0);
  final electricity = electricityCostDay(powerW, elecPrice);
  final profit = revenue - fee - electricity;
  return {
    'coins': gross,
    'revenue': revenue,
    'fee': fee,
    'electricity': electricity,
    'profit': profit,
  };
}

double breakevenPrice(
    double grossCoins, double powerW, double elecPrice, double poolFeePct) {
  final electricity = electricityCostDay(powerW, elecPrice);
  final denom = grossCoins * (1 - poolFeePct / 100.0);
  if (denom <= 0) return 0.0;
  return electricity / denom;
}

double? roiDays(double hardwareCost, double profitPerDay) {
  if (hardwareCost <= 0 || profitPerDay <= 0) return null;
  return hardwareCost / profitPerDay;
}

class Scenario {
  final double mult;
  final double price;
  final double profit;
  Scenario(this.mult, this.price, this.profit);
}

List<Scenario> priceScenarios(double currentPrice, double grossCoins,
    double powerW, double elecPrice, double poolFeePct, List<double> mults) {
  final electricity = electricityCostDay(powerW, elecPrice);
  final out = <Scenario>[];
  for (final mult in mults) {
    final price = currentPrice * mult;
    final revenue = grossCoins * price;
    final fee = revenue * (poolFeePct / 100.0);
    out.add(Scenario(mult, price, revenue - fee - electricity));
  }
  return out;
}
