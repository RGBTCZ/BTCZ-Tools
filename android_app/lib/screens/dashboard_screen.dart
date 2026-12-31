import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../config/config.dart';
import '../core/i18n.dart';
import '../core/format.dart';
import '../core/mining_calc.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/about_sheet.dart';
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
        actions: [
          IconButton(
            visualDensity: VisualDensity.compact,
            onPressed: () => showAboutSheet(context),
            icon: const Icon(Icons.info_outline, color: C.muted),
          ),
          _LangButton(app: app),
          const SizedBox(width: 8),
          _CurrencyToggle(app: app),
          const SizedBox(width: 12),
        ],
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
                SectionTitle(t('dash.network')),
                if (d.net != null) _networkGrid(d.net!) else _unavailable(),
                SectionTitle(t('dash.earnings')),
                if (d.hasAddr)
                  _miningRow(d)
                else
                  _hint(t('dash.setAddress')),
                SectionTitle(t('dash.market')),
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
                  title: t('dash.blockHeight'),
                  value: formatBtcz(net.height.toDouble(), 0),
                  icon: Icons.layers_outlined)),
          const SizedBox(width: 10),
          Expanded(
              child: StatCard(
                  title: t('dash.difficulty'),
                  value: NumberFmt.two(net.difficulty),
                  icon: Icons.speed_outlined)),
        ]),
        const SizedBox(height: 10),
        Row(children: [
          Expanded(
              child: StatCard(
                  title: t('dash.netHashrate'),
                  value: formatHashrate(net.networkHashps()),
                  icon: Icons.hub_outlined)),
          const SizedBox(width: 10),
          Expanded(
              child: StatCard(
                  title: t('dash.reward'),
                  value: '${formatBtcz(net.blockReward, 0)} BTCZ',
                  subtitle: t('dash.toMiner', {'v': formatBtcz(net.minerReward, 0)}),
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
      c(t('dash.today'), d.t1),
      const SizedBox(width: 10),
      c(t('dash.d7'), d.t7),
      const SizedBox(width: 10),
      c(t('dash.d30'), d.t30),
    ]);
  }

  Widget _marketRow(MarketData m, AppState app) {
    final up = m.change24h >= 0;
    return Column(children: [
      Row(children: [
        Expanded(
            child: StatCard(
                title: t('dash.priceEur'),
                value: formatBtcz(m.priceEur, 8),
                icon: Icons.euro)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: t('dash.priceUsd'),
                value: formatBtcz(m.priceUsd, 8),
                icon: Icons.attach_money)),
      ]),
      const SizedBox(height: 10),
      Row(children: [
        Expanded(
            child: StatCard(
                title: t('dash.change24h'),
                value: '${up ? '+' : ''}${m.change24h.toStringAsFixed(2)} %',
                accent: up ? C.ok : C.err,
                icon: up ? Icons.trending_up : Icons.trending_down)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: t('dash.marketCap'),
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
    final unitTxt = t('unit.perDay', {'sym': app.symbol});
    return Column(children: [
      SectionTitle(t('dash.profitability')),
      Row(children: [
        Expanded(
            child: StatCard(
                title: t('dash.revenue'),
                value: (res['revenue'] ?? 0).toStringAsFixed(4),
                subtitle: unitTxt)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: t('dash.electricity'),
                value: '-${(res['electricity'] ?? 0).toStringAsFixed(4)}',
                subtitle: unitTxt,
                accent: C.err)),
        const SizedBox(width: 10),
        Expanded(
            child: StatCard(
                title: t('dash.profit'),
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

  Widget _unavailable() => _hint(t('common.unavailable'));

  Widget _errorList() => ListView(
        children: [
          const SizedBox(height: 120),
          Center(
              child: Text(t('common.loadError'),
                  textAlign: TextAlign.center,
                  style: const TextStyle(color: C.muted))),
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

class _LangButton extends StatelessWidget {
  final AppState app;
  const _LangButton({required this.app});
  @override
  Widget build(BuildContext context) {
    return PopupMenuButton<String>(
      tooltip: 'Language',
      color: C.cardHi,
      onSelected: app.setLang,
      itemBuilder: (_) => kLangs
          .map((l) => PopupMenuItem<String>(
                value: l,
                child: Row(children: [
                  Icon(Icons.check,
                      size: 16,
                      color: app.lang == l ? C.accent : Colors.transparent),
                  const SizedBox(width: 8),
                  Text(kLangLabels[l]!, style: const TextStyle(color: C.text)),
                ]),
              ))
          .toList(),
      child: Container(
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 7),
        decoration:
            BoxDecoration(color: C.card, borderRadius: BorderRadius.circular(10)),
        child: Row(mainAxisSize: MainAxisSize.min, children: [
          const Icon(Icons.language, size: 16, color: C.muted),
          const SizedBox(width: 6),
          Text(kLangFlags[app.lang] ?? 'EN',
              style: const TextStyle(
                  color: C.text, fontWeight: FontWeight.w700, fontSize: 12)),
        ]),
      ),
    );
  }
}
