import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:firebase_database/firebase_database.dart';
import 'dart:async';

class IotService {
  static const String _pin = "1234";
  static const String _localUrl = 'http://device.local/command'; // Change to IP (e.g. 192.168.1.50) if mDNS fails

  // Tier 1 + Tier 2 waterfall
  static Future<String?> sendCommand(String command) async {
    // 1. Try Direct Wi-Fi
    try {
      final response = await http.post(
        Uri.parse(_localUrl),
        body: jsonEncode({'pin': _pin, 'command': command}),
        headers: {'Content-Type': 'application/json'},
      ).timeout(const Duration(seconds: 3));
      
      if (response.statusCode == 200) {
        return null; // Success locally
      }
      final body = jsonDecode(response.body);
      return body['message'] ?? 'Device error';
    } catch (_) {
      print('Local HTTP failed, falling back to Firebase DB...');
    }

    // 2. Try Cloud Database (Firebase RTDB)
    try {
      await FirebaseDatabase.instance.ref('device/command').set({
        'pin': _pin,
        'command': command,
        'timestamp': ServerValue.timestamp,
      }).timeout(const Duration(seconds: 10));
      
      return null; // Success via cloud
    } catch (e) { 
      return 'NETWORK_ERROR: $e';
    }
  }
}
