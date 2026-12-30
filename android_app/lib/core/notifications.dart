import 'package:flutter_local_notifications/flutter_local_notifications.dart';

final FlutterLocalNotificationsPlugin fln = FlutterLocalNotificationsPlugin();

const _channelHigh = AndroidNotificationDetails(
  'btcz_alerts',
  'BTCZ Alertes',
  channelDescription: 'Alertes mining BTCZ (son + vibration)',
  importance: Importance.high,
  priority: Priority.high,
);

const _channelSilent = AndroidNotificationDetails(
  'btcz_alerts_silent',
  'BTCZ Alertes (silencieux)',
  channelDescription: 'Alertes mining BTCZ sans son ni vibration',
  importance: Importance.low,
  priority: Priority.low,
  playSound: false,
  enableVibration: false,
);

int _id = 100;

Future<void> initNotifications() async {
  const android = AndroidInitializationSettings('@mipmap/ic_launcher');
  const init = InitializationSettings(android: android);
  await fln.initialize(init);
}

Future<bool> requestNotifPermission() async {
  final android = fln
      .resolvePlatformSpecificImplementation<AndroidFlutterLocalNotificationsPlugin>();
  final granted = await android?.requestNotificationsPermission();
  return granted ?? true;
}

Future<void> showNotif(String title, String body, {bool silent = false}) async {
  final details =
      NotificationDetails(android: silent ? _channelSilent : _channelHigh);
  await fln.show(_id++, title, body, details);
}
