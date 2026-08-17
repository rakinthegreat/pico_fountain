import 'package:firebase_core/firebase_core.dart';
import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'notification_service.dart';

class AnalyticsService extends ChangeNotifier {
  final DatabaseReference _telemetryRef = FirebaseDatabase.instance.ref('device/telemetry');
  final DatabaseReference _statusRef = FirebaseDatabase.instance.ref('device/status');
  final DatabaseReference _historyRef = FirebaseDatabase.instance.ref('device/history');
  
  bool isPumpOn = false;
  int uptimeSeconds = 0;
  bool isDeviceConnected = false;
  String? localIp;
  String lastConnectionMethod = 'None';
  
  int totalCycles = 0;
  int historicalUptimeSeconds = 0;

  AnalyticsService() {
    _listenToFirebase();
  }

  void _listenToFirebase() {
    _telemetryRef.onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        
        // Update local state
        bool newPumpState = data['pump_state'] == 'ON';
        uptimeSeconds = data['uptime_seconds'] ?? 0;
        
        // Handle persistent notification for safety
        if (newPumpState && !isPumpOn) {
          if (!kIsWeb) {
            NotificationService().showPumpActiveNotification();
          }
        } else if (!newPumpState && isPumpOn) {
          if (!kIsWeb) {
             NotificationService().cancelPumpNotification();
          }
        }
        
        isPumpOn = newPumpState;
        notifyListeners();
      }
    });

    // Listen for the ESP8266 connection status (powered by OnDisconnect)
    _statusRef.onValue.listen((event) {
       if (event.snapshot.value != null) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
          isDeviceConnected = data['connected'] == true;
          if (data.containsKey('local_ip')) {
             localIp = data['local_ip'] as String?;
          }
          notifyListeners();
       }
    });

    // Listen for historical data
    _historyRef.onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        
        int tempCycles = 0;
        int tempUptime = 0;
        
        data.forEach((key, value) {
          final record = Map<String, dynamic>.from(value as Map);
          tempCycles++;
          tempUptime += (record['duration'] as num?)?.toInt() ?? 0;
        });
        
        totalCycles = tempCycles;
        historicalUptimeSeconds = tempUptime;
        notifyListeners();
      }
    });
  }

  void setLastConnectionMethod(String method) {
    lastConnectionMethod = method;
    notifyListeners();
  }

  void setOptimisticPumpState(bool state) {
    isPumpOn = state;
    notifyListeners();
  }
}
