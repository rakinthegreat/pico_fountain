import 'package:flutter_local_notifications/flutter_local_notifications.dart';

class NotificationService {
  static final NotificationService _instance = NotificationService._internal();
  factory NotificationService() => _instance;
  NotificationService._internal();

  final FlutterLocalNotificationsPlugin _flutterLocalNotificationsPlugin = FlutterLocalNotificationsPlugin();
  
  bool _isInitialized = false;

  Future<void> init() async {
    if (_isInitialized) return;

    const AndroidInitializationSettings initializationSettingsAndroid =
        AndroidInitializationSettings('@mipmap/launcher_icon');
        
    const InitializationSettings initializationSettings = InitializationSettings(
      android: initializationSettingsAndroid,
    );

    await _flutterLocalNotificationsPlugin.initialize(settings: initializationSettings);
    _isInitialized = true;
  }

  Future<void> showPumpActiveNotification() async {
    if (!_isInitialized) await init();

    const AndroidNotificationDetails androidPlatformChannelSpecifics =
        AndroidNotificationDetails(
      'pump_status_channel', 
      'Pump Status',
      channelDescription: 'Persistent notification when the pump is active',
      importance: Importance.max,
      priority: Priority.high,
      ongoing: true, // Makes it persistent/non-dismissible
      autoCancel: false,
    );
    const NotificationDetails platformChannelSpecifics =
        NotificationDetails(android: androidPlatformChannelSpecifics);
        
    await _flutterLocalNotificationsPlugin.show(
      id: 0, 
      title: 'Pico Fountain Active',
      body: 'The pump is currently running. Tap to open app.',
      notificationDetails: platformChannelSpecifics,
    );
  }

  Future<void> cancelPumpNotification() async {
    await _flutterLocalNotificationsPlugin.cancel(id: 0);
  }
}
