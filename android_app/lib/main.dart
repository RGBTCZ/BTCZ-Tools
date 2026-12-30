import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'core/background.dart';
import 'core/format.dart';
import 'core/notifications.dart';
import 'core/settings.dart';
import 'core/theme.dart';
import 'state/app_state.dart';
import 'screens/home_shell.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final settings = await Settings.load();
  await initNotifications();
  await initBackground();
  final cfg = settings.getJson('alerts');
  if (cfg['enabled'] == true) {
    final m = asInt(cfg['intervalMin']);
    await scheduleAlerts(m >= 15 ? m : 15);
  }
  runApp(BtczApp(settings: settings));
}

class BtczApp extends StatelessWidget {
  final Settings settings;
  const BtczApp({required this.settings});

  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider(
      create: (_) => AppState(settings),
      child: MaterialApp(
        title: 'BTCZ Tools',
        debugShowCheckedModeBanner: false,
        theme: buildTheme(),
        home: const HomeShell(),
      ),
    );
  }
}
