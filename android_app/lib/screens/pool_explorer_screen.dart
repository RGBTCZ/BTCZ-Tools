import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/config.dart';
import '../core/i18n.dart';
import '../core/format.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/panel.dart';
import '../widgets/section_title.dart';

class _Row {
  final Pool pool;
  final PoolLive live;
  final double share;
  _Row(this.pool, this.live, this.share);
}

class _PoolData {
  final NetworkStats? net;
  final List<_Row> rows;
  _PoolData(this.net, this.rows);
}

class PoolExplorerScreen extends StatefulWidget {
  const PoolExplorerScreen();
  @override
  State<PoolExplorerScreen> createState() => _PoolExplorerScreenState();
}

class _PoolExplorerScreenState extends State<PoolExplorerScreen> {
  late Future<_PoolData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_PoolData> _load() async {
    final dl = context.read<AppState>().dl;
    NetworkStats? net;
    try {
      net = await dl.networkStats();
    } catch (_) {}
    final live = await dl.poolsLive();
    final netHash = net?.networkHashps() ?? 0;
    final rows = <_Row>[];
    for (int i = 0; i < kActivePools.length; i++) {
      final p = kActivePools[i];
      final l = i < live.length ? live[i] : PoolLive(name: p.name, ok: false);
      final share = netHash > 0 ? l.hashps / netHash * 100 : 0.0;
      rows.add(_Row(p, l, share));
    }
    rows.sort((a, b) {
      if (a.live.ok != b.live.ok) return a.live.ok ? -1 : 1;
      return b.live.hashps.compareTo(a.live.hashps);
    });
    return _PoolData(net, rows);
  }

  Future<void> _refresh() async {
    context.read<AppState>().dl.clearCache();
    final d = await _load();
    if (mounted) setState(() => _future = Future.value(d));
  }

  @override
  Widget build(BuildContext context) {
    context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        titleSpacing: 20,
        title: Text(t('pools.title'),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: RefreshIndicator(
        color: C.accent,
        backgroundColor: C.card,
        onRefresh: _refresh,
        child: FutureBuilder<_PoolData>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const Center(
                  child: CircularProgressIndicator(color: C.accent));
            }
            final d = snap.data;
            if (d == null) return _err();
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                _header(d),
                SectionTitle(t('pools.active')),
                ...d.rows.map(_card),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _header(_PoolData d) {
    final net = d.net;
    return Panel(
      color: C.cardHi,
      borderColor: C.accentDark,
      child: Row(children: [
        const Icon(Icons.hub, color: C.accent),
        const SizedBox(width: 12),
        Expanded(
          child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(t('pools.netHashrate').toUpperCase(),
                style: TextStyle(
                    fontSize: 10.5, color: C.muted, letterSpacing: 0.6)),
            const SizedBox(height: 4),
            Text(net != null ? formatHashrate(net.networkHashps()) : '--',
                style: const TextStyle(
                    fontSize: 18, fontWeight: FontWeight.w700, color: C.accent)),
          ]),
        ),
        Text(t('pools.count', {'n': '${d.rows.length}'}),
            style: const TextStyle(color: C.muted)),
      ]),
    );
  }

  Widget _card(_Row r) {
    final l = r.live;
    final p = r.pool;
    final fee = (l.ok && l.fee != null) ? l.fee! : (p.fee ?? 0);
    final color = l.ok ? (l.hashps > 0 ? C.ok : C.warn) : C.err;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Row(children: [
            Container(
                width: 9,
                height: 9,
                decoration: BoxDecoration(color: color, shape: BoxShape.circle)),
            const SizedBox(width: 8),
            Expanded(
                child: Text(p.name,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: C.text))),
            _schemeBadge(p.scheme),
            const SizedBox(width: 8),
            Text('${_fmtFee(fee)} %',
                style: const TextStyle(color: C.muted, fontSize: 12.5)),
          ]),
          const SizedBox(height: 12),
          if (l.ok) ...[
            Text(formatHashrate(l.hashps),
                style: const TextStyle(
                    fontSize: 20, fontWeight: FontWeight.w800, color: C.accent)),
            const SizedBox(height: 8),
            _shareBar(r.share),
            const SizedBox(height: 10),
            Row(children: [
              _metric(t('pools.share'), '${r.share.toStringAsFixed(1)} %'),
              _metric(t('pools.workers'), '${l.workerCount}'),
              _metric(t('pools.minPayout'),
                  p.minPay != null ? formatBtcz(p.minPay!, 0) : '--'),
            ]),
          ] else
            Text(t('pools.unavailable'),
                style: TextStyle(color: C.muted, fontSize: 12.5)),
        ]),
      ),
    );
  }

  String _fmtFee(double fee) =>
      fee == fee.roundToDouble() ? fee.toStringAsFixed(0) : fee.toStringAsFixed(1);

  Widget _shareBar(double sharePct) {
    final frac = (sharePct / 100).clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(4),
      child: Stack(children: [
        Container(height: 6, color: C.bg),
        FractionallySizedBox(
            widthFactor: frac,
            child: Container(height: 6, color: C.accentDark)),
      ]),
    );
  }

  Widget _schemeBadge(String scheme) {
    final s = scheme.toUpperCase();
    Color c = C.info;
    if (s.contains('SOLO')) {
      c = C.mine;
    } else if (s.contains('PPLNS')) {
      c = C.accent;
    }
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
      decoration: BoxDecoration(
          color: c.withValues(alpha: 0.15),
          borderRadius: BorderRadius.circular(6)),
      child: Text(scheme.isEmpty ? '?' : scheme,
          style: TextStyle(
              color: c, fontSize: 10.5, fontWeight: FontWeight.w600)),
    );
  }

  Widget _metric(String label, String value) => Expanded(
        child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 9.5, color: C.muted, letterSpacing: 0.5)),
          const SizedBox(height: 3),
          Text(value,
              style: const TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: C.text)),
        ]),
      );

  Widget _err() => ListView(children: [
        SizedBox(height: 120),
        Center(
            child: Text(t('common.loadError'),
                textAlign: TextAlign.center, style: TextStyle(color: C.muted))),
      ]);
}
