import 'dart:convert';
import 'package:firebase_core/firebase_core.dart';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';
import 'analytics_service.dart';

class IotService {
  static const String _pin = "REDACTED_PIN";
  static const String _localUrl = 'http://device.local/command'; // Change to IP (e.g. 192.168.1.50) if mDNS fails

  // Tier 1 + Tier 2 waterfall
  static Future<String?> sendCommand(String command, AnalyticsService analytics) async {
    // 1. Try Direct Wi-Fi
    try {
      // Prioritize the discovered IP from Firebase, fallback to mDNS
      String targetUrl = analytics.localIp != null 
          ? 'http://${analytics.localIp}/command' 
          : _localUrl;

      final response = await http.post(
        Uri.parse(targetUrl),
        body: jsonEncode({'pin': _pin, 'command': command}),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 3));
      
      if (response.statusCode == 200) {
        analytics.setLastConnectionMethod('Direct Wi-Fi');
        return null; // Success locally
      }
      final body = jsonDecode(response.body);
      return body['message'] ?? 'Device error';
    } catch (_) {
      print('Local HTTP failed, falling back to Firebase DB...');
    }

    // 2. Try Cloud Database (Firebase RTDB)
    try {
      // Fallback Tier 2: Write command to Firebase RTDB
      print('Tier 1 HTTP Failed. Falling back to Tier 2 (Firebase)');
      await FirebaseDatabase.instance.ref('device/command').set({
        'pin': _pin,
        'command': command,
        'timestamp': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 10));
      
      analytics.setLastConnectionMethod('Firebase Cloud');
      return null; // Success via cloud
    } catch (e) { 
      return 'NETWORK_ERROR: $e';
    }
  }
}
