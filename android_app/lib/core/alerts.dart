import 'datalayer.dart';
import 'format.dart';
import 'i18n.dart';
import 'settings.dart';

// Moteur d'alertes : compare l'etat courant au dernier etat memorise,
// declenche des notifications via [show] (title, body, silent).
Future<void> runAlertChecks(DataLayer dl, Settings s,
    Future<void> Function(String, String, bool) show) async {
  final cfg = s.getJson('alerts');
  if (cfg['enabled'] != true) return;
  final silent = cfg['silent'] == true;

  final state = Map<String, dynamic>.from(s.getJson('alert_state'));
  final currency = s.getString('currency', 'EUR');
  double fiat(double eur, double usd) => currency == 'USD' ? usd : eur;
  final symbol = currency == 'USD' ? '\u0024' : '\u20AC';

  // 1) Prix
  if (cfg['priceOn'] == true) {
    final target = asDouble(cfg['priceTarget']);
    if (target > 0) {
      try {
        final m = await dl.marketData();
        final cur = fiat(m.priceEur, m.priceUsd);
        final last = state['price'] == null ? null : asDouble(state['price']);
        state['price'] = cur;
        if (last != null && cur > 0) {
          final dir = '${cfg['priceDir'] ?? 'any'}';
          final up = last < target && target <= cur;
          final down = last > target && target >= cur;
          final fire = (dir == 'up' && up) ||
              (dir == 'down' && down) ||
              (dir == 'any' && (up || down));
          if (fire) {
            await show(t('notif.priceTitle'),
                t('notif.priceBody', {'t': formatFiat(target, symbol: symbol, decimals: 8), 'c': formatFiat(cur, symbol: symbol, decimals: 8)}),
                silent);
          }
        }
      } catch (_) {}
    }
  }

  // 2) Rigs : hors ligne + paiement
  final rigs = s.getList('rigs');
  if (cfg['rigOffline'] == true || cfg['payment'] == true) {
    final rigHp =
        Map<String, dynamic>.from(state['rigHp'] is Map ? state['rigHp'] : {});
    final received = Map<String, dynamic>.from(
        state['received'] is Map ? state['received'] : {});
    final seen = <String>{};
    for (final r in rigs) {
      final m = r as Map;
      final addr = '${m['address'] ?? ''}';
      final pool = '${m['pool'] ?? ''}';
      if (addr.isEmpty) continue;

      if (cfg['rigOffline'] == true) {
        try {
          final w = await dl.workerStats(pool, addr);
          if (w != null && w.ok) {
            final key = '$pool|$addr';
            final prev = rigHp[key] == null ? null : asDouble(rigHp[key]);
            rigHp[key] = w.hashps;
            if (prev != null) {
              if (prev > 0 && w.hashps == 0) {
                await show(t('notif.rigOffTitle'),
                    t('notif.rigOffBody', {'pool': pool, 'addr': shortAddr(addr)}), silent);
              } else if (prev == 0 && w.hashps > 0) {
                await show(t('notif.rigOnTitle'),
                    t('notif.rigOnBody', {'pool': pool, 'addr': shortAddr(addr)}), silent);
              }
            }
          }
        } catch (_) {}
      }

      if (cfg['payment'] == true && !seen.contains(addr)) {
        seen.add(addr);
        try {
          final tot = await dl.addressReceived(addr);
          final prev = received[addr] == null ? null : asDouble(received[addr]);
          received[addr] = tot;
          if (prev != null && tot > prev + 1e-8) {
            await show(t('notif.payTitle'),
                t('notif.payBody', {'v': formatBtcz(tot - prev, 4), 'addr': shortAddr(addr)}),
                silent);
          }
        } catch (_) {}
      }
    }
    state['rigHp'] = rigHp;
    state['received'] = received;
  }

  // 3) Difficulte reseau
  if (cfg['diffOn'] == true) {
    final thr = asDouble(cfg['diffThreshold']);
    try {
      final net = await dl.networkStats();
      final diff = net.difficulty;
      final last = state['diff'] == null ? null : asDouble(state['diff']);
      state['diff'] = diff;
      if (last != null && last > 0 && diff > 0) {
        final pct = (diff - last) / last * 100;
        if (pct.abs() >= (thr <= 0 ? 5 : thr)) {
          final sign = pct >= 0 ? '+' : '';
          await show(t('notif.diffTitle'),
              t('notif.diffBody', {'v': '$sign${pct.toStringAsFixed(1)}'}),
              silent);
        }
      }
    } catch (_) {}
  }

  await s.setJson('alert_state', state);
}
