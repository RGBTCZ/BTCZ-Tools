import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../config/config.dart';
import '../core/i18n.dart';
import '../core/format.dart';
import '../core/mining_calc.dart';
import '../core/models.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/panel.dart';
import '../widgets/section_title.dart';
import '../widgets/stat_card.dart';

class ProfitabilityScreen extends StatefulWidget {
  const ProfitabilityScreen();
  @override
  State<ProfitabilityScreen> createState() => _ProfitabilityScreenState();
}

class _ProfitabilityScreenState extends State<ProfitabilityScreen> {
  final _hashrate = TextEditingController();
  final _power = TextEditingController();
  final _elec = TextEditingController();
  final _fee = TextEditingController();
  final _hardware = TextEditingController();
  String _unit = 'KSol/s';

  bool _loading = false;
  String? _error;
  _ProfitResult? _result;

  @override
  void initState() {
    super.initState();
    final saved = context.read<AppState>().s.getJson('profit');
    _hashrate.text = '${saved['hashrate'] ?? ''}';
    _power.text = '${saved['power'] ?? ''}';
    _elec.text = '${saved['elec'] ?? ''}';
    _fee.text = '${saved['fee'] ?? ''}';
    _hardware.text = '${saved['hardware'] ?? ''}';
    _unit = '${saved['unit'] ?? 'KSol/s'}';
    if (!kSolUnits.containsKey(_unit)) _unit = 'KSol/s';
  }

  @override
  void dispose() {
    for (final c in [_hashrate, _power, _elec, _fee, _hardware]) {
      c.dispose();
    }
    super.dispose();
  }

  void _save() {
    context.read<AppState>().s.setJson('profit', {
      'hashrate': _hashrate.text,
      'unit': _unit,
      'power': _power.text,
      'elec': _elec.text,
      'fee': _fee.text,
      'hardware': _hardware.text,
    });
  }

  void _applyGpu(GpuPreset g) {
    setState(() {
      _unit = 'Sol/s';
      _hashrate.text = g.sols.toStringAsFixed(0);
      _power.text = g.watts.toStringAsFixed(0);
    });
  }

  Future<void> _compute() async {
    _save();
    setState(() {
      _loading = true;
      _error = null;
    });
    final app = context.read<AppState>();
    try {
      final net = await app.dl.networkStats();
      final market = await app.dl.marketData();
      final price = app.fiat(market.priceEur, market.priceUsd);
      final hSolps = parseNum(_hashrate.text) * (kSolUnits[_unit] ?? 1);
      final power = parseNum(_power.text);
      final elec = parseNum(_elec.text);
      final fee = parseNum(_fee.text);
      final hardware = parseNum(_hardware.text);
      final res = profitability(hSolps, power, elec, fee, price,
          net.networkHashps(), net.blockTime, net.minerReward);
      final gross = res['coins'] ?? 0;
      final be = breakevenPrice(gross, power, elec, fee);
      final roi = roiDays(hardware, res['profit'] ?? 0);
      final scen = priceScenarios(
          price, gross, power, elec, fee, [0.25, 0.5, 1, 2, 5, 10]);
      setState(() {
        _result = _ProfitResult(res, gross, be, roi, price, scen, net);
        _loading = false;
      });
    } catch (e) {
      setState(() {
        _error = t('prof.netError');
        _loading = false;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        titleSpacing: 20,
        title: Text(t('prof.title'),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          _gpuPicker(),
          const SizedBox(height: 14),
          _form(),
          const SizedBox(height: 16),
          FilledButton(
            style: FilledButton.styleFrom(
                backgroundColor: C.accent,
                foregroundColor: Colors.black,
                minimumSize: const Size.fromHeight(48)),
            onPressed: _loading ? null : _compute,
            child: _loading
                ? const SizedBox(
                    width: 20,
                    height: 20,
                    child: CircularProgressIndicator(
                        strokeWidth: 2, color: Colors.black))
                : Text(t('prof.compute'),
                    style: TextStyle(fontWeight: FontWeight.w700)),
          ),
          if (_error != null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(_error!,
                  style: const TextStyle(color: C.err), textAlign: TextAlign.center),
            ),
          if (_result != null) _results(_result!, app),
        ],
      ),
    );
  }

  Widget _gpuPicker() {
    return Panel(
      child: Row(
        children: [
          const Icon(Icons.developer_board, color: C.muted, size: 20),
          const SizedBox(width: 10),
          Expanded(
            child: DropdownButtonHideUnderline(
              child: DropdownButton<String>(
                isExpanded: true,
                dropdownColor: C.cardHi,
                hint: Text(t('prof.gpuHint'),
                    style: TextStyle(color: C.muted)),
                value: null,
                style: const TextStyle(color: C.text),
                items: kGpuPresets
                    .map((g) => DropdownMenuItem(
                        value: g.name,
                        child: Text('${g.name}  -  ${g.sols.toStringAsFixed(0)} Sol/s')))
                    .toList(),
                onChanged: (name) {
                  final g = kGpuPresets.firstWhere((e) => e.name == name);
                  _applyGpu(g);
                },
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _form() {
    return Panel(
      child: Column(
        children: [
          Row(children: [
            Expanded(
              flex: 3,
              child: _field(_hashrate, t('prof.hashrate'), number: true),
            ),
            const SizedBox(width: 10),
            Expanded(
              flex: 2,
              child: DropdownButtonFormField<String>(
                value: _unit,
                isExpanded: true,
                dropdownColor: C.cardHi,
                style: const TextStyle(color: C.text),
                decoration: _dec(t('prof.unit')),
                items: kSolUnits.keys
                    .map((u) => DropdownMenuItem(value: u, child: Text(u)))
                    .toList(),
                onChanged: (v) => setState(() => _unit = v ?? _unit),
              ),
            ),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _field(_power, t('prof.power'), number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field(_elec, t('prof.elec'), number: true)),
          ]),
          const SizedBox(height: 12),
          Row(children: [
            Expanded(child: _field(_fee, t('prof.fee'), number: true)),
            const SizedBox(width: 10),
            Expanded(child: _field(_hardware, t('prof.hardware'), number: true)),
          ]),
        ],
      ),
    );
  }

  Widget _field(TextEditingController c, String label, {bool number = false}) {
    return TextField(
      controller: c,
      style: const TextStyle(color: C.text),
      keyboardType: number
          ? const TextInputType.numberWithOptions(decimal: true)
          : TextInputType.text,
      inputFormatters: number
          ? [FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))]
          : null,
      decoration: _dec(label),
    );
  }

  InputDecoration _dec(String label) => InputDecoration(
        labelText: label,
        labelStyle: const TextStyle(color: C.muted),
        isDense: true,
        enabledBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: C.border)),
        focusedBorder: const UnderlineInputBorder(
            borderSide: BorderSide(color: C.accent)),
      );

  Widget _results(_ProfitResult r, AppState app) {
    final profit = r.res['profit'] ?? 0;
    final sym = app.symbol;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        SectionTitle(t('prof.resultDay')),
        Panel(
          child: Column(
            children: [
              _line(t('prof.production'), '${formatBtcz(r.gross, 2)} BTCZ', C.accent),
              _line(t('prof.revenue'), formatFiat(r.res['revenue'] ?? 0, symbol: sym, decimals: 4), C.text),
              _line(t('prof.poolFee'), '-${formatFiat(r.res['fee'] ?? 0, symbol: sym, decimals: 4)}', C.muted),
              _line(t('prof.electricity'), '-${formatFiat(r.res['electricity'] ?? 0, symbol: sym, decimals: 4)}', C.err),
              const Divider(color: C.border, height: 20),
              _line(t('prof.profit'), '${profit >= 0 ? '+' : ''}${formatFiat(profit, symbol: sym, decimals: 4)}',
                  profit >= 0 ? C.ok : C.err, bold: true),
            ],
          ),
        ),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(
            child: StatCard(
              title: t('prof.breakeven'),
              value: formatFiat(r.breakeven, symbol: sym, decimals: 10),
              subtitle: r.breakeven > r.price ? t('prof.aboveNow') : t('prof.reached'),
              accent: r.breakeven > r.price ? C.warn : C.ok,
            ),
          ),
          const SizedBox(width: 10),
          Expanded(
            child: StatCard(
              title: t('prof.roi'),
              value: r.roi == null ? '--' : t('prof.days', {'n': r.roi!.toStringAsFixed(0)}),
              subtitle: r.roi == null ? t('prof.notProfitable') : t('prof.toRepay'),
              accent: r.roi == null ? C.muted : C.accent,
            ),
          ),
        ]),
        SectionTitle(t('prof.scenarios')),
        Panel(
          child: Column(
            children: r.scenarios.map((s) {
              final p = s.profit;
              return Padding(
                padding: const EdgeInsets.symmetric(vertical: 5),
                child: Row(
                  children: [
                    SizedBox(
                      width: 48,
                      child: Text('x${s.mult.toStringAsFixed(s.mult < 1 ? 2 : 0)}',
                          style: const TextStyle(color: C.muted, fontSize: 12)),
                    ),
                    Expanded(
                      child: Text(formatFiat(s.price, symbol: sym, decimals: 8),
                          style: const TextStyle(color: C.text, fontSize: 13)),
                    ),
                    Text('${p >= 0 ? '+' : ''}${formatFiat(p, symbol: sym, decimals: 2)}/j',
                        style: TextStyle(
                            color: p >= 0 ? C.ok : C.err,
                            fontWeight: FontWeight.w600,
                            fontSize: 13)),
                  ],
                ),
              );
            }).toList(),
          ),
        ),
        const SizedBox(height: 8),
        Text(t('prof.footer', {'h': formatHashrate(r.net.networkHashps()), 'p': formatFiat(r.price, symbol: sym, decimals: 8)}),
            style: const TextStyle(color: C.muted, fontSize: 11)),
      ],
    );
  }

  Widget _line(String label, String value, Color color, {bool bold = false}) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        mainAxisAlignment: MainAxisAlignment.spaceBetween,
        children: [
          Text(label,
              style: TextStyle(
                  color: C.muted,
                  fontSize: bold ? 15 : 13,
                  fontWeight: bold ? FontWeight.w700 : FontWeight.w400)),
          Text(value,
              style: TextStyle(
                  color: color,
                  fontSize: bold ? 16 : 13,
                  fontWeight: bold ? FontWeight.w800 : FontWeight.w600,
                  fontFeatures: const [FontFeature.tabularFigures()])),
        ],
      ),
    );
  }
}

class _ProfitResult {
  final Map<String, double> res;
  final double gross;
  final double breakeven;
  final double? roi;
  final double price;
  final List<Scenario> scenarios;
  final NetworkStats net;
  _ProfitResult(this.res, this.gross, this.breakeven, this.roi, this.price,
      this.scenarios, this.net);
}
