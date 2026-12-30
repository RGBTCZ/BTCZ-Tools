import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../core/background.dart';
import '../core/format.dart';
import '../core/notifications.dart';
import '../core/settings.dart';
import '../core/theme.dart';
import '../state/app_state.dart';
import '../widgets/panel.dart';
import '../widgets/section_title.dart';

class AlertsScreen extends StatefulWidget {
  const AlertsScreen();
  @override
  State<AlertsScreen> createState() => _AlertsScreenState();
}

class _AlertsScreenState extends State<AlertsScreen> {
  late Settings _s;
  bool _enabled = false;
  int _interval = 15;
  bool _rigOffline = true;
  bool _payment = true;
  bool _priceOn = false;
  String _priceDir = 'any';
  bool _diffOn = false;
  bool _silent = false;
  final _priceTarget = TextEditingController();
  final _diffThreshold = TextEditingController(text: '10');
  String? _permNote;

  @override
  void initState() {
    super.initState();
    _s = context.read<AppState>().s;
    final c = _s.getJson('alerts');
    _enabled = c['enabled'] == true;
    _interval = asInt(c['intervalMin']) >= 15 ? asInt(c['intervalMin']) : 15;
    _rigOffline = c['rigOffline'] != false;
    _payment = c['payment'] != false;
    _priceOn = c['priceOn'] == true;
    _priceDir = '${c['priceDir'] ?? 'any'}';
    _diffOn = c['diffOn'] == true;
    _silent = c['silent'] == true;
    if (c['priceTarget'] != null) _priceTarget.text = '${c['priceTarget']}';
    if (c['diffThreshold'] != null) _diffThreshold.text = '${c['diffThreshold']}';
  }

  @override
  void dispose() {
    _priceTarget.dispose();
    _diffThreshold.dispose();
    super.dispose();
  }

  Map<String, dynamic> _cfg() => {
        'enabled': _enabled,
        'intervalMin': _interval,
        'rigOffline': _rigOffline,
        'payment': _payment,
        'priceOn': _priceOn,
        'priceTarget': parseNum(_priceTarget.text),
        'priceDir': _priceDir,
        'diffOn': _diffOn,
        'diffThreshold': parseNum(_diffThreshold.text),
        'silent': _silent,
      };

  Future<void> _save({bool reschedule = false}) async {
    await _s.setJson('alerts', _cfg());
    if (_enabled && reschedule) await scheduleAlerts(_interval);
  }

  Future<void> _toggleMaster(bool v) async {
    if (v) {
      final granted = await requestNotifPermission();
      if (!granted) {
        setState(() => _permNote =
            'Notifications refusees. Autorise-les dans les reglages Android pour recevoir les alertes.');
      } else {
        _permNote = null;
      }
      setState(() => _enabled = true);
      await _save();
      await scheduleAlerts(_interval);
    } else {
      setState(() => _enabled = false);
      await _save();
      await cancelAlerts();
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(
        backgroundColor: C.bg,
        titleSpacing: 20,
        title: const Text('Alertes',
            style: TextStyle(fontWeight: FontWeight.w800, fontSize: 22)),
      ),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 4, 16, 28),
        children: [
          Panel(
            color: _enabled ? C.cardHi : C.card,
            borderColor: _enabled ? C.accentDark : C.border,
            child: Row(
              children: [
                Icon(Icons.notifications_active,
                    color: _enabled ? C.accent : C.muted),
                const SizedBox(width: 12),
                const Expanded(
                  child: Text('Surveillance en arriere-plan',
                      style: TextStyle(
                          fontWeight: FontWeight.w700, color: C.text, fontSize: 15)),
                ),
                Switch(
                  value: _enabled,
                  onChanged: _toggleMaster,
                ),
              ],
            ),
          ),
          if (_permNote != null)
            Padding(
              padding: const EdgeInsets.only(top: 8, left: 4),
              child: Text(_permNote!,
                  style: const TextStyle(color: C.warn, fontSize: 12.5)),
            ),
          Opacity(
            opacity: _enabled ? 1 : 0.45,
            child: IgnorePointer(
              ignoring: !_enabled,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  const SectionTitle('Frequence'),
                  _intervalRow(),
                  const SectionTitle('Que surveiller'),
                  _switchTile('Rig hors ligne', 'Hashrate d\u2019un rig qui tombe a zero',
                      _rigOffline, (v) {
                    setState(() => _rigOffline = v);
                    _save();
                  }),
                  _switchTile('Paiement recu', 'Nouveau BTCZ recu sur une adresse suivie',
                      _payment, (v) {
                    setState(() => _payment = v);
                    _save();
                  }),
                  _priceBlock(),
                  _diffBlock(),
                  const SectionTitle('Style'),
                  _switchTile('Notification silencieuse',
                      'Sans son ni vibration', _silent, (v) {
                    setState(() => _silent = v);
                    _save();
                  }),
                  const SectionTitle('Test'),
                  Panel(
                    child: Row(
                      children: [
                        const Expanded(
                          child: Text('Envoyer une notification de test',
                              style: TextStyle(color: C.text)),
                        ),
                        FilledButton(
                          style: FilledButton.styleFrom(
                              backgroundColor: C.accentDark),
                          onPressed: () => showNotif('BTCZ Tools',
                              'Les notifications fonctionnent \u2713',
                              silent: _silent),
                          child: const Text('Tester'),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(height: 14),
                  const Text(
                    'Android verifie au minimum toutes les 15 min, et peut espacer davantage en veille pour economiser la batterie. Pour une fiabilite maximale, desactive l\u2019optimisation batterie pour BTCZ Tools.',
                    style: TextStyle(color: C.muted, fontSize: 12, height: 1.4),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }

  Widget _intervalRow() {
    return Row(
      children: [15, 30, 60].map((m) {
        final sel = _interval == m;
        return Expanded(
          child: Padding(
            padding: const EdgeInsets.only(right: 8),
            child: GestureDetector(
              onTap: () {
                setState(() => _interval = m);
                _save(reschedule: true);
              },
              child: Panel(
                color: sel ? C.accentDark : C.card,
                borderColor: sel ? C.accent : C.border,
                padding: const EdgeInsets.symmetric(vertical: 14),
                child: Center(
                  child: Text('$m min',
                      style: TextStyle(
                          color: sel ? Colors.white : C.muted,
                          fontWeight: FontWeight.w700)),
                ),
              ),
            ),
          ),
        );
      }).toList(),
    );
  }

  Widget _switchTile(
      String title, String sub, bool value, ValueChanged<bool> onChanged) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(title,
                      style: const TextStyle(
                          color: C.text, fontWeight: FontWeight.w600)),
                  const SizedBox(height: 2),
                  Text(sub, style: const TextStyle(color: C.muted, fontSize: 12)),
                ],
              ),
            ),
            Switch(value: value, onChanged: onChanged),
          ],
        ),
      ),
    );
  }

  Widget _priceBlock() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text('Seuil de prix',
                    style: TextStyle(
                        color: C.text, fontWeight: FontWeight.w600)),
              ),
              Switch(
                  value: _priceOn,
                  onChanged: (v) {
                    setState(() => _priceOn = v);
                    _save();
                  }),
            ]),
            if (_priceOn) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _priceTarget,
                style: const TextStyle(color: C.text),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                ],
                onChanged: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'Prix cible',
                  labelStyle: TextStyle(color: C.muted),
                  isDense: true,
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: C.border)),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: C.accent)),
                ),
              ),
              const SizedBox(height: 10),
              Row(
                children: [
                  _dirChip('any', 'Franchi'),
                  _dirChip('up', 'A la hausse'),
                  _dirChip('down', 'A la baisse'),
                ],
              ),
            ],
          ],
        ),
      ),
    );
  }

  Widget _dirChip(String key, String label) {
    final sel = _priceDir == key;
    return Padding(
      padding: const EdgeInsets.only(right: 8),
      child: GestureDetector(
        onTap: () {
          setState(() => _priceDir = key);
          _save();
        },
        child: Container(
          padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 8),
          decoration: BoxDecoration(
            color: sel ? C.accentDark : C.card,
            borderRadius: BorderRadius.circular(8),
            border: Border.all(color: sel ? C.accent : C.border),
          ),
          child: Text(label,
              style: TextStyle(
                  color: sel ? Colors.white : C.muted, fontSize: 12.5)),
        ),
      ),
    );
  }

  Widget _diffBlock() {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Panel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(children: [
              const Expanded(
                child: Text('Saut de difficulte',
                    style: TextStyle(
                        color: C.text, fontWeight: FontWeight.w600)),
              ),
              Switch(
                  value: _diffOn,
                  onChanged: (v) {
                    setState(() => _diffOn = v);
                    _save();
                  }),
            ]),
            if (_diffOn) ...[
              const SizedBox(height: 8),
              TextField(
                controller: _diffThreshold,
                style: const TextStyle(color: C.text),
                keyboardType: const TextInputType.numberWithOptions(decimal: true),
                inputFormatters: [
                  FilteringTextInputFormatter.allow(RegExp(r'[0-9.,]'))
                ],
                onChanged: (_) => _save(),
                decoration: const InputDecoration(
                  labelText: 'Seuil de variation (%)',
                  labelStyle: TextStyle(color: C.muted),
                  isDense: true,
                  enabledBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: C.border)),
                  focusedBorder: UnderlineInputBorder(
                      borderSide: BorderSide(color: C.accent)),
                ),
              ),
            ],
          ],
        ),
      ),
    );
  }
}
