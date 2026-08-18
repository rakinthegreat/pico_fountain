import 'package:firebase_database/firebase_database.dart';
import 'package:flutter/foundation.dart';
import 'dart:async';
import 'notification_service.dart';

class SessionRecord {
  final int startTime;
  final int duration;
  SessionRecord({required this.startTime, required this.duration});
}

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
  List<SessionRecord> sessionHistory = [];

  AnalyticsService() {
    _listenToFirebase();
  }

  Timer? _heartbeatTimer;

  void _resetHeartbeat() {
    isDeviceConnected = true;
    _heartbeatTimer?.cancel();
    _heartbeatTimer = Timer(const Duration(seconds: 35), () {
      isDeviceConnected = false;
      notifyListeners();
    });
  }

  void _listenToFirebase() {
    _telemetryRef.onValue.listen((event) {
      if (event.snapshot.value != null) {
        final data = Map<String, dynamic>.from(event.snapshot.value as Map);
        
        _resetHeartbeat();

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

    // Listen for the ESP8266 local IP
    _statusRef.onValue.listen((event) {
       if (event.snapshot.value != null) {
          final data = Map<String, dynamic>.from(event.snapshot.value as Map);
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
        List<SessionRecord> tempHistory = [];
        
        data.forEach((key, value) {
          final record = Map<String, dynamic>.from(value as Map);
          tempCycles++;
          tempUptime += (record['duration'] as num?)?.toInt() ?? 0;
          tempHistory.add(SessionRecord(
            startTime: (record['timestamp'] as num?)?.toInt() ?? 0,
            duration: (record['duration'] as num?)?.toInt() ?? 0,
          ));
        });
        
        tempHistory.sort((a, b) => b.startTime.compareTo(a.startTime));
        
        totalCycles = tempCycles;
        historicalUptimeSeconds = tempUptime;
        sessionHistory = tempHistory;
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

  Future<void> clearHistory() async {
    await FirebaseDatabase.instance.ref('device/history').remove();
    sessionHistory.clear();
    notifyListeners();
  }

  Future<bool> verifyAndClearHistory(String pin) async {
    final ref = FirebaseDatabase.instance.ref('device/security/reset_pin');
    final snapshot = await ref.get();
    final correctPin = snapshot.value?.toString();
    if (correctPin != null && pin == correctPin) {
      await clearHistory();
      return true;
    }
    return false;
  }
}
