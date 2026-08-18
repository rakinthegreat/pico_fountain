import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:network_info_plus/network_info_plus.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'analytics_service.dart';

class IotService {
  static const String _localUrl = 'http://device.local/command'; // Change to IP (e.g. 192.168.1.50) if mDNS fails
  
  static String? _cachedOfflineIp;
  static Future<String?> _scanForDevice() async {
    if (kIsWeb) return null;

    try {
      final info = NetworkInfo();
      final wifiIP = await info.getWifiIP();
      if (wifiIP == null) return null;

      final subnet = wifiIP.substring(0, wifiIP.lastIndexOf('.'));
      final completer = Completer<String?>();
      int pending = 254;

      for (int i = 1; i < 255; i++) {
        final targetIp = '$subnet.$i';
        http.get(Uri.parse('http://$targetIp/ping')).timeout(const Duration(milliseconds: 300)).then((res) {
          if (res.statusCode == 200 && res.body.contains("PicoFountain")) {
            if (!completer.isCompleted) completer.complete(targetIp);
          }
        }).catchError((_) {}).whenComplete(() {
          pending--;
          if (pending == 0 && !completer.isCompleted) completer.complete(null);
        });
      }
      return await completer.future;
    } catch (_) {
      return null;
    }
  }

  // Tier 1 + Tier 2 waterfall
  static Future<String?> sendCommand(String command, AnalyticsService analytics) async {
    final prefs = await SharedPreferences.getInstance();
    final String pin = prefs.getString('COMM_PIN') ?? "0000";

    // 1. Try Direct Wi-Fi
    try {
      if (analytics.localIp == null && _cachedOfflineIp == null && !kIsWeb) {
        print('Firebase IP missing. Running offline ping sweep...');
        _cachedOfflineIp = await _scanForDevice();
      }

      String targetUrl = analytics.localIp != null 
          ? 'http://${analytics.localIp}/command' 
          : (_cachedOfflineIp != null ? 'http://$_cachedOfflineIp/command' : _localUrl);

      final response = await http.post(
        Uri.parse(targetUrl),
        body: jsonEncode({'pin': pin, 'command': command}),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 3));
      
      if (response.statusCode == 200) {
        analytics.setLastConnectionMethod('Direct Wi-Fi');
        analytics.setOptimisticPumpState(command == 'TURN_ON');
        return null; // Success locally
      }
      final body = jsonDecode(response.body);
      return body['message'] ?? 'Device error';
    } catch (_) {
      print('Tier 1 HTTP Failed. Falling back to Tier 2 (Firebase)');
    }

    // 2. Try Cloud Database (Firebase RTDB)
    // Workaround: To prevent Firebase from sending optimized string deltas 
    // (which the current firmware ignores), we delete the node first. 
    // This forces Firebase to broadcast the next write as a full JSON object.
    await FirebaseDatabase.instance.ref('device/command').remove();
    await Future.delayed(const Duration(milliseconds: 50)); // Tiny buffer
    
    try {
      await FirebaseDatabase.instance.ref('device/command').set({
        'pin': pin,
        'command': command,
        'timestamp': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 10));
      
      analytics.setLastConnectionMethod('Firebase Cloud');
      analytics.setOptimisticPumpState(command == 'TURN_ON');
      return null; // Success via cloud
    } catch (e) { 
      return 'NETWORK_ERROR: $e';
    }
  }
}
