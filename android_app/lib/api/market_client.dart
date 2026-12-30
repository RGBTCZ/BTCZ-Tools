import '../config/config.dart';
import '../core/format.dart';
import '../core/http.dart';
import '../core/models.dart';

class MarketClient {
  Future<MarketData> getPrice() async {
    final data = await httpGetJson(kCoingeckoPrice, params: {
      'ids': kCoingeckoId,
      'vs_currencies': 'eur,usd',
      'include_24hr_change': 'true',
      'include_market_cap': 'true',
      'include_24hr_vol': 'true',
    });
    final coin = (data is Map && data[kCoingeckoId] is Map)
        ? Map<String, dynamic>.from(data[kCoingeckoId])
        : <String, dynamic>{};
    return MarketData(
      priceEur: asDouble(coin['eur']),
      priceUsd: asDouble(coin['usd']),
      change24h: asDouble(coin['eur_24h_change']),
      marketCapEur: asDouble(coin['eur_market_cap']),
      marketCapUsd: asDouble(coin['usd_market_cap']),
      volume24hEur: asDouble(coin['eur_24h_vol']),
    );
  }
}
