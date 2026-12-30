import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/config.dart';
import '../core/format.dart';
import '../core/mining_calc.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/section_title.dart';
import '../widgets/stat_card.dart';

class _DashData {
  final NetworkStats? net;
  final MarketData? market;
  final double t1, t7, t30;
  final bool hasAddr;
  _DashData(this.net, this.market, this.t1, this.t7, this.t30, this.hasAddr);
}

class DashboardScreen extends StatefulWidget {
  const DashboardScreen();
  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  late Future<_DashData> _future;

  @override
  void initState() {
    super.initState();
    _future = _load();
  }

  Future<_DashData> _load() async {
    final app = context.read<AppState>();
    final dl = app.dl;
    NetworkStats? net;
    MarketData? market;
    try {
      net = await dl.networkStats();
    } catch (_) {}
    try {
      market = await dl.marketData();
    } catch (_) {}
    double t1 = 0, t7 = 0, t30 = 0;
    final addrs = app.rigAddresses;
    final now = DateTime.now().toUtc().millisecondsSinceEpoch ~/ 1000;
    for (final addr in addrs) {
      try {
        final txs = await dl.addressTxns(addr, maxDays: 30);
        for (final tx in txs) {
          if (!tx.isMining) continue;
          if (tx.time >= now - 86400) t1 += tx.value;
          if (tx.time >= now - 7 * 86400) t7 += tx.value;
          if (tx.time >= now - 30 * 86400) t30 += tx.value;
        }
      } catch (_) {}
    }
    return _DashData(net, market, t1, t7, t30, addrs.isNotEmpty);
  }

  Future<void> _refresh() async {
    context.read<AppState>().dl.clearCache();
    final data = await _load();
    if (mounted) setState(() => _future = Future.value(data));
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        titleSpacing: 20,
        title: Row(children: [
          Image.asset('assets/logo.png', width: 30, height: 30),
          const SizedBox(width: 10),
          const Text('BTCZ Tools',
              style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        ]),
        actions: [_CurrencyToggle(app: app), const SizedBox(width: 12)],
      ),
      body: RefreshIndicator(
        color: C.accent,
        backgroundColor: C.card,
        onRefresh: _refresh,
        child: FutureBuilder<_DashData>(
          future: _future,
          builder: (context, snap) {
            if (snap.connectionState == ConnectionState.waiting) {
              return const _LoadingList();
            }
            final d = snap.data;
            if (d == null) {
              return _errorList();
            }
            return ListView(
              padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
              children: [
                const SectionTitle('Reseau'),
                if (d.net != null) _networkGrid(d.net!) else _unavailable(),
                const SectionTitle('Tes gains'),
                if (d.hasAddr)
                  _miningRow(d)
                else
                  _hint('Ajoute un rig dans l\u2019onglet Mes Rigs pour voir tes gains.'),
                const SectionTitle('Marche'),
                if (d.market != null)
                  _marketRow(d.market!, app)
                else
                  _unavailable(),
                if (d.net != null && d.market != null) _profitSection(d, app),
                const SizedBox(height: 10),
              ],
            );
          },
        ),
      ),
    );
  }

  Widget _networkGrid(NetworkStats net) {
    return Column(
      children: [
        Row(children: [
          Expanded(
              child: StatCard(
                  title: 'Hauteur bloc',
                  value: formatBtcz(net.height.toDouble(), 0),
                  icon: Icons.layers_outlined)),
          const SizedBox(width: 10),
          Expanded(
              child: StatCard(
                  title: 'Difficulte',
                  value: NumberFmt.two(net.difficulty),
                  icon: Icons.speed_outlined)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: StatCard(
                  title: 'Hashrate reseau',
                  value: formatHashrate(net.networkHashps()),
                  icon: Icons.hub_outlined)),
          const SizedBox(width: 10),
          Expanded(
              child: StatCard(
                  title: 'Recompense',
                  value: '${formatBtcz(net.blockReward, 0)} BTCZ',
                  subtitle: 'mineur ${formatBtcz(net.minerReward, 0)}',
                  accent: C.accent,
                  icon: Icons.card_giftcard)),
        ]),
      ],
    );
  }

  Widget _miningRow(_DashData d) {
    Widget c(String t, double v) => Expanded(
          child: StatCard(
              title: t,
              value: formatBtcz(v, 2),
              subtitle: 'BTCZ',
              accent: C.accent),
        );
    return Row(children: [
      c('Aujourd\u2019hui', d.t1),
      const SizedBox(width: 10),
      c('7 jours', d.t7),
      const SizedBox(width: 10),
      c('30 jours', d.t30),
    ]);
  }

  Widget _marketRow(MarketData m, AppState app) {
    final up = m.change24h >= 0;
    return Column(children: [
      Row(children: [
        Expanded(
            child: StatCard(
                title: 'Prix EUR',
                value: formatBtcz(m.priceEur, 8),
                icon: Icons.euro)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: 'Prix USD',
                value: formatBtcz(m.priceUsd, 8),
                icon: Icons.attach_money)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: StatCard(
                title: 'Variation 24h',
                value: '${up ? '+' : ''}${m.change24h.toStringAsFixed(2)} %',
                accent: up ? C.ok : C.err,
                icon: up ? Icons.trending_up : Icons.trending_down)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: 'Capitalisation',
                value:
                    '${formatBtcz(app.fiat(m.marketCapEur, m.marketCapUsd), 0)} ${app.symbol}',
                icon: Icons.pie_chart_outline)),
      ]),
    ]);
  }

  Widget _profitSection(_DashData d, AppState app) {
    final saved = app.s.getJson('profit');
    final hashrate = parseNum('${saved['hashrate'] ?? ''}');
    if (hashrate <= 0) return const SizedBox.shrink();
    final unit = '${saved['unit'] ?? 'KSol/s'}';
    final hSolps = hashrate * (kSolUnits[unit] ?? 1);
    final price = app.fiat(d.market!.priceEur, d.market!.priceUsd);
    final res = profitability(
        hSolps,
        parseNum('${saved['power'] ?? ''}'),
        parseNum('${saved['elec'] ?? ''}'),
        parseNum('${saved['fee'] ?? ''}'),
        price,
        d.net!.networkHashps(),
        d.net!.blockTime,
        d.net!.minerReward);
    final profit = res['profit'] ?? 0;
    final unitTxt = '${app.symbol}/j';
    return Column(children: [
      const SectionTitle('Rentabilite'),
      Row(children: [
        Expanded(
            child: StatCard(
                title: 'Revenu',
                value: (res['revenue'] ?? 0).toStringAsFixed(4),
                subtitle: unitTxt)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: 'Electricite',
                value: '-${(res['electricity'] ?? 0).toStringAsFixed(4)}',
                subtitle: unitTxt,
                accent: C.err)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: 'Profit',
                value: '${profit >= 0 ? '+' : ''}${profit.toStringAsFixed(4)}',
                subtitle: unitTxt,
                accent: profit >= 0 ? C.ok : C.err)),
      ]),
    ]);
  }

  Widget _hint(String text) => Padding(
        padding: const EdgeInsets.symmetric(vertical: 6, horizontal: 4),
        child: Text(text, style: const TextStyle(color: C.warn, fontSize: 12.5)),
      );

  Widget _unavailable() => _hint('Donnees indisponibles. Tire pour rafraichir.');

  Widget _errorList() => ListView(
        children: const [
          SizedBox(height: 120),
          Center(
              child: Text('Erreur de chargement.\nTire vers le bas pour reessayer.',
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted))),
        ],
      );
}

class NumberFmt {
  static String two(double v) => formatBtcz(v, 2);
}

class _CurrencyToggle extends StatelessWidget {
  final AppState app;
  const _CurrencyToggle({required this.app});
  @override
  Widget build(BuildContext context) {
    Widget b(String code, String sym) {
      final sel = app.currency == code;
      return GestureDetector(
        onTap: () => app.setCurrency(code),
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
          decoration: BoxDecoration(
            color: sel ? C.accentDark : Colors.transparent,
            borderRadius: BorderRadius.circular(8),
          ),
          child: Text(sym,
              style: TextStyle(
                  color: sel ? Colors.white : C.muted,
                  fontWeight: FontWeight.w700)),
        ),
      );
    }

    return Container(
      padding: const EdgeInsets.all(3),
      decoration: BoxDecoration(
          color: C.card, borderRadius: BorderRadius.circular(10)),
      child: Row(mainAxisSize: MainAxisSize.min, children: [
        b('EUR', '\u20AC'),
        b('USD', '\u0024'),
      ]),
    );
  }
}

class _LoadingList extends StatelessWidget {
  const _LoadingList();
  @override
  Widget build(BuildContext context) {
    return ListView(
      children: const [
        SizedBox(height: 160),
        Center(child: CircularProgressIndicator(color: C.accent)),
      ],
    );
  }
}
