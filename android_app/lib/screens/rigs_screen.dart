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

class RigsScreen extends StatefulWidget {
  const RigsScreen();
  @override
  State<RigsScreen> createState() => _RigsScreenState();
}

class _RigsScreenState extends State<RigsScreen> {
  Future<RigsBundle>? _future;

  @override
  void initState() {
    super.initState();
    _reload();
  }

  void _reload({bool clear = false}) {
    final app = context.read<AppState>();
    if (clear) app.dl.clearCache();
    setState(() {
      _future = app.rigs.isEmpty
          ? Future.value(RigsBundle([], 0, 0, 0, 0, 0))
          : app.dl.loadRigs(List.from(app.rigs));
    });
  }

  Future<void> _refresh() async {
    _reload(clear: true);
    await _future;
  }

  void _addRigDialog() {
    final addrCtrl = TextEditingController();
    final pools = kWorkerPools;
    String selected = pools.first.name;
    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(builder: (ctx, setLocal) {
          return AlertDialog(
            backgroundColor: C.card,
            title: Text(t('rigs.addTitle'),
                style: TextStyle(color: C.text, fontSize: 18)),
            content: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                TextField(
                  controller: addrCtrl,
                  style: const TextStyle(color: C.text),
                  decoration: InputDecoration(
                    labelText: t('rigs.address'),
                    labelStyle: TextStyle(color: C.muted),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: C.border)),
                    focusedBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: C.accent)),
                  ),
                ),
                const SizedBox(height: 16),
                DropdownButtonFormField<String>(
                  value: selected,
                  isExpanded: true,
                  dropdownColor: C.cardHi,
                  style: const TextStyle(color: C.text),
                  decoration: InputDecoration(
                    labelText: t('rigs.pool'),
                    labelStyle: TextStyle(color: C.muted),
                    enabledBorder: UnderlineInputBorder(
                        borderSide: BorderSide(color: C.border)),
                  ),
                  items: pools
                      .map((p) => DropdownMenuItem(
                          value: p.name, child: Text(p.name)))
                      .toList(),
                  onChanged: (v) => setLocal(() => selected = v ?? selected),
                ),
              ],
            ),
            actions: [
              TextButton(
                  onPressed: () => Navigator.pop(ctx),
                  child: Text(t('common.cancel'),
                      style: TextStyle(color: C.muted))),
              FilledButton(
                style: FilledButton.styleFrom(backgroundColor: C.accentDark),
                onPressed: () {
                  final addr = addrCtrl.text.trim();
                  if (addr.isEmpty) return;
                  context.read<AppState>().addRig(addr, selected);
                  Navigator.pop(ctx);
                  _reload();
                },
                child: Text(t('common.add')),
              ),
            ],
          );
        });
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppState>();
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        titleSpacing: 20,
        title: Text(t('rigs.title'),
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
        actions: [
          IconButton(
              onPressed: _refresh,
              icon: const Icon(Icons.refresh, color: C.muted)),
          const SizedBox(width: 6),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        backgroundColor: C.accent,
        foregroundColor: Colors.black,
        onPressed: _addRigDialog,
        icon: const Icon(Icons.add),
        label: Text(t('rigs.add'), style: const TextStyle(fontWeight: FontWeight.w700)),
      ),
      body: app.rigs.isEmpty
          ? _empty()
          : RefreshIndicator(
              color: C.accent,
              backgroundColor: C.card,
              onRefresh: _refresh,
              child: FutureBuilder<RigsBundle>(
                future: _future,
                builder: (context, snap) {
                  if (snap.connectionState == ConnectionState.waiting) {
                    return const Center(
                        child: CircularProgressIndicator(color: C.accent));
                  }
                  final b = snap.data ?? RigsBundle([], 0, 0, 0, 0, 0);
                  return ListView(
                    padding: const EdgeInsets.fromLTRB(16, 4, 16, 90),
                    children: [
                      _totalPanel(b, app),
                      SectionTitle(t('rigs.rigs')),
                      ...List.generate(b.rigs.length,
                          (i) => _rigCard(b.rigs[i], i, app)),
                    ],
                  );
                },
              ),
            ),
    );
  }

  Widget _totalPanel(RigsBundle b, AppState app) {
    Widget cell(String label, String value, {Color? color}) => Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(label.toUpperCase(),
                  style: const TextStyle(
                      fontSize: 10, color: C.muted, letterSpacing: 0.5)),
              const SizedBox(height: 4),
              Text(value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                      color: color ?? C.text)),
            ],
          ),
        );
    return Panel(
      color: C.cardHi,
      borderColor: C.accentDark,
      padding: const EdgeInsets.all(18),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(children: [
            const Icon(Icons.bolt, color: C.accent, size: 18),
            const SizedBox(width: 6),
            Text(t('rigs.total'),
                style: TextStyle(
                    color: C.accent,
                    fontWeight: FontWeight.w800,
                    letterSpacing: 1)),
            const Spacer(),
            Text(t('rigs.count', {'n': '${b.rigs.length}'}),
                style: const TextStyle(color: C.muted, fontSize: 12)),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            cell(t('rigs.hashrate'), formatHashrate(b.totalHashps), color: C.accent),
            cell(t('rigs.workers'), '${b.totalWorkers}'),
          ]),
          const SizedBox(height: 14),
          Row(children: [
            cell(t('rigs.balance'), '${formatBtcz(b.totalBalance, 2)}'),
            cell(t('rigs.paid'), '${formatBtcz(b.totalPaid, 2)}'),
          ]),
        ],
      ),
    );
  }

  Widget _rigCard(RigResult r, int index, AppState app) {
    final w = r.worker;
    final online = w.ok && w.hashps > 0;
    final color = !w.ok
        ? C.err
        : online
            ? C.ok
            : C.warn;
    final statusTxt = !w.ok
        ? t('rigs.poolError')
        : online
            ? t('rigs.online')
            : t('rigs.offline');
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              Container(
                  width: 9,
                  height: 9,
                  decoration:
                      BoxDecoration(color: color, shape: BoxShape.circle)),
              const SizedBox(width: 8),
              Expanded(
                child: Text(r.pool,
                    style: const TextStyle(
                        fontWeight: FontWeight.w700, color: C.text)),
              ),
              Text(statusTxt,
                  style: TextStyle(color: color, fontSize: 12, fontWeight: FontWeight.w600)),
              IconButton(
                visualDensity: VisualDensity.compact,
                onPressed: () {
                  app.removeRig(index);
                  _reload();
                },
                icon: const Icon(Icons.close, size: 18, color: C.muted),
              ),
            ]),
            Padding(
              padding: const EdgeInsets.only(left: 17, bottom: 6),
              child: Text(shortAddr(r.address),
                  style: const TextStyle(color: C.muted, fontSize: 12)),
            ),
            if (w.ok)
              Wrap(
                spacing: 18,
                runSpacing: 10,
                children: [
                  _metric(t('rigs.hashrate'), formatHashrate(w.hashps), C.accent),
                  _metric(t('rigs.workers'), '${w.workers}', C.text),
                  _metric(t('rigs.balance'), formatBtcz(w.balance, 4), C.text),
                  if (w.immature > 0)
                    _metric(t('rigs.immature'), formatBtcz(w.immature, 4), C.mine),
                  _metric(t('rigs.paid'), formatBtcz(w.paid, 4), C.text),
                ],
              )
            else
              Padding(
                padding: EdgeInsets.only(left: 17, top: 2),
                child: Text(t('rigs.noData'),
                    style: TextStyle(color: C.muted, fontSize: 12)),
              ),
          ],
        ),
      ),
    );
  }

  Widget _metric(String label, String value, Color color) => Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(label.toUpperCase(),
              style: const TextStyle(
                  fontSize: 9.5, color: C.muted, letterSpacing: 0.5)),
          const SizedBox(height: 3),
          Text(value,
              style: TextStyle(
                  fontSize: 14, fontWeight: FontWeight.w700, color: color)),
        ],
      );

  Widget _empty() => Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Icon(Icons.memory_outlined, size: 56, color: C.accentDark),
              const SizedBox(height: 16),
              Text(t('rigs.emptyTitle'),
                  style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w700,
                      color: C.text)),
              const SizedBox(height: 8),
              Text(
                  t('rigs.emptyBody'),
                  textAlign: TextAlign.center,
                  style: TextStyle(color: C.muted, height: 1.4)),
            ],
          ),
        ),
      );
}
