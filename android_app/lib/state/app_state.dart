import 'package:flutter/foundation.dart';
import '../core/datalayer.dart';
import '../core/i18n.dart';
import '../core/settings.dart';

class AppState extends ChangeNotifier {
  final Settings s;
  final DataLayer dl = DataLayer();

  String currency = 'EUR';
  String lang = 'en';
  List<Map<String, String>> rigs = [];

  AppState(this.s) {
    currency = s.getString('currency', 'EUR');
    lang = s.getString('lang', 'en');
    setI18nLang(lang);
    rigs = s.getList('rigs').map<Map<String, String>>((e) {
      final m = e as Map;
      return {
        'address': '${m['address'] ?? ''}',
        'pool': '${m['pool'] ?? ''}',
      };
    }).toList();
  }

  String get symbol => currency == 'USD' ? '\u0024' : '\u20AC';
  double fiat(double eur, double usd) => currency == 'USD' ? usd : eur;

  void setCurrency(String c) {
    if (c != 'EUR' && c != 'USD') return;
    currency = c;
    s.setString('currency', c);
    notifyListeners();
  }

  void setLang(String l) {
    if (!kLangs.contains(l)) return;
    lang = l;
    setI18nLang(l);
    s.setString('lang', l);
    notifyListeners();
  }

  void addRig(String address, String pool) {
    rigs.add({'address': address.trim(), 'pool': pool});
    _persist();
    notifyListeners();
  }

  void removeRig(int i) {
    if (i < 0 || i >= rigs.length) return;
    rigs.removeAt(i);
    _persist();
    notifyListeners();
  }

  List<String> get rigAddresses {
    final seen = <String>{};
    for (final r in rigs) {
      final a = r['address'] ?? '';
      if (a.isNotEmpty) seen.add(a);
    }
    return seen.toList();
  }

  void _persist() => s.setJson('rigs', rigs);
}
