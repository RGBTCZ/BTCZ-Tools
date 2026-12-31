import 'package:workmanager/workmanager.dart';
import 'alerts.dart';
import 'datalayer.dart';
import 'i18n.dart';
import 'notifications.dart';
import 'settings.dart';

const String kAlertTask = 'btcz_alert_check';

@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    try {
      await initNotifications();
      final s = await Settings.load();
      setI18nLang(s.getString('lang', 'en'));
      final dl = DataLayer();
      await runAlertChecks(
          dl, s, (t, b, silent) => showNotif(t, b, silent: silent));
    } catch (_) {}
    return Future.value(true);
  });
}

Future<void> initBackground() async {
  await Workmanager().initialize(callbackDispatcher, isInDebugMode: false);
}

Future<void> scheduleAlerts(int intervalMin) async {
  final mins = intervalMin < 15 ? 15 : intervalMin;
  await Workmanager().cancelByUniqueName(kAlertTask);
  await Workmanager().registerPeriodicTask(
    kAlertTask,
    kAlertTask,
    frequency: Duration(minutes: mins),
  );
}

Future<void> cancelAlerts() async {
  await Workmanager().cancelByUniqueName(kAlertTask);
}
