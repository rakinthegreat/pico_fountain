# Dual-Tier IoT Communication Architecture (ESP8266 & Flutter)

This document outlines the architecture and implementation specifications for a resilient IoT control system. It utilizes a dual-tier communication strategy (Direct Local Wi-Fi and Cloud Backend) to guarantee that hardware commands (e.g., turning on/off a pump) succeed under various network conditions, supporting both Android and Web Flutter clients.

---

## 1. Architecture Overview

The system is designed to provide maximum reliability by automatically falling back through two different communication channels in order of speed and availability:

1. **Tier 1: Direct Local Wi-Fi (HTTP)**
   - **Use Case:** The Flutter app (phone/browser) and the ESP8266 are on the exact same local Wi-Fi network.
   - **Why:** Fastest response time (< 50ms), no internet connection required, completely local.
   - **Mechanism:** HTTP POST requests directly to the ESP8266's local IP or mDNS address (`http://device.local/command`).

2. **Tier 2: Cloud Database (Firebase RTDB)**
   - **Use Case:** The Flutter app is on a cellular network (or different Wi-Fi), but the ESP8266 has internet access.
   - **Why:** Allows remote control from anywhere in the world and persists analytics securely and for free.
   - **Mechanism:** The Flutter app writes commands directly to the Firebase Realtime Database. The ESP8266 (using `Firebase-ESP-Client`) listens to this database in real-time, executes the command, and writes its state back. No MQTT broker or serverless functions are required.

> [!NOTE]
> Unlike the ESP32, the **ESP8266 does not support Bluetooth/BLE**. Therefore, there is no Bluetooth fallback tier in this architecture.

---

## 1.1 Physical Hardware Override (DPDT Switch)

*   **Manual Control:** The system incorporates a physical 6-pin DPDT (Double Pole Double Throw) switch to manually control the pump.
*   **State Syncing:** To ensure that Firebase analytics and the Flutter app's persistent notification remain accurate, the ESP8266 must read the physical state of this switch (e.g., via a digital GPIO input).
*   **Behavior:** Toggling the physical switch immediately changes the pump state locally and triggers the ESP8266 to publish a state change payload directly to Firebase RTDB. This guarantees the app is instantly notified even when the pump is controlled manually.

---

## 2. Security & Authentication (Hardcoded PIN)

The system uses a simple hardcoded PIN to prevent unauthorized access.

1. **Validation:** Every incoming command via Firebase (or HTTP) must include the hardcoded PIN.
2. **Implementation:** The ESP8266 checks the incoming payload's PIN against a `const String SECRET_PIN = "1234";` defined in its firmware. If it doesn't match, the command is ignored.

---

## 3. Communication Specifications

### 3.1 Direct Local Wi-Fi (HTTP)
*   **Protocol:** HTTP
*   **Method:** `POST`
*   **Endpoint:** `/command`
*   **Payload (JSON):** 
    ```json
    {
      "pin": "1234",
      "command": "TURN_ON", // or any specific parameters
      "userId": "optional_id"
    }
    ```
*   **ESP8266 Response:**
    *   `200 OK`: `{"status":"success"}`
    *   `401 Unauthorized`: `{"status":"error", "message":"Invalid PIN"}`
    *   `400 Bad Request`: `{"status":"error", "message":"Missing parameters or hardware busy"}`
    *   **Flutter App Integration:** The Flutter app reads the HTTP response code and body. If it receives a `200`, it shows a green "Success" Snackbar. If it receives a `400` or `401`, it extracts the `message` from the JSON body and displays it in a red error Snackbar.

### 3.2 Cloud Database (Firebase RTDB)
*   **Nodes / Structure:**
    *   **Command Node:** `/device/command` (ESP8266 listens, App writes)
    *   **Status/Telemetry Node:** `/device/telemetry` (ESP8266 writes, App listens)
*   **Command Payload (JSON):**
    *   Written to Firebase by the Flutter app.
    *   *Example:* `{"pin": "1234", "command": "TURN_ON", "timestamp": 1690000000}`
*   **Telemetry Payload (JSON):**
    *   Written immediately upon state change by the ESP8266.
    *   *Example:* `{"uptime_seconds": 3600, "pump_state": "ON", "last_updated": 1690000005}`
    *   *Offline Sync:* If internet is lost but the pump is activated via Local Wi-Fi, the ESP8266 queues the state change and pushes it to Firebase once reconnected.
*   **Analytics & Connection Status:**
    *   Firebase RTDB tracks: Connected/Disconnected status (via Firebase Realtime Database Presence/OnDisconnect features), total times on, start/end timestamps, and duration.
*   **Flutter App Integration:**
    *   When sending a command, the Flutter app writes directly to the `/device/command` node in Firebase RTDB.
    *   The app streams the `/device/telemetry` node for real-time analytics and status updates.
    *   **Persistent Notification:** The app MUST display a persistent foreground notification (e.g., via `flutter_local_notifications`) the entire time the pump is `ON`. This acts as a crucial safety reminder since there is no physical dry-run sensor.

---

## 4. Flutter App Implementation Logic (Dart pseudo-code)

The core logic in your `IoTService.dart` should resemble the following waterfall approach:

```dart
Future<String?> sendCommand({required String pin, required String command}) async {
  // 1. Try Direct Wi-Fi
  try {
    final response = await http.post(
      Uri.parse('http://device.local/command'),
      body: jsonEncode({'pin': pin, 'command': command}),
    ).timeout(Duration(seconds: 3));
    
    if (response.statusCode == 200) return null; // Success
    final body = jsonDecode(response.body);
    return body['message'] ?? 'Dispenser error';
  } catch (_) { /* Failed, move to Tier 2 */ }

  // 2. Try Cloud Database (Firebase)
  try {
    await FirebaseDatabase.instance.ref('device/command').set({
      'pin': pin,
      'command': command,
      'timestamp': ServerValue.timestamp,
    }).timeout(Duration(seconds: 10));
    
    return null; // Success
  } catch (_) { 
    return 'NETWORK_ERROR';
  }
}
```

## 5. Android Permissions & Setup Flow

To ensure the Flutter app can communicate over the local network and the internet, you must configure Android permissions correctly. 

### 5.1 AndroidManifest.xml
Even for a simple Wi-Fi/MQTT setup, Android requires explicit permission to access the network. Add the following to your `android/app/src/main/AndroidManifest.xml`:

```xml
<manifest xmlns:android="http://schemas.android.com/apk/res/android">
    <!-- Required for Local Wi-Fi (Tier 1) and Firebase (Tier 2) -->
    <uses-permission android:name="android.permission.INTERNET" />
    <uses-permission android:name="android.permission.ACCESS_NETWORK_STATE" />
    
    <!-- (Optional) If you ever upgrade to ESP32 and need BLE Fallback -->
    <!-- <uses-permission android:name="android.permission.BLUETOOTH_SCAN" /> -->
    <!-- <uses-permission android:name="android.permission.BLUETOOTH_CONNECT" /> -->
    <!-- <uses-permission android:name="android.permission.ACCESS_FINE_LOCATION" /> -->
```

*(Note: `INTERNET` and `ACCESS_NETWORK_STATE` are "Normal" permissions, meaning Android grants them automatically at install time. You do not need a popup dialog for these.)*

### 5.2 Local Network Considerations (Android 9+)
If you are sending HTTP POST requests to a local non-HTTPS IP (e.g., `http://192.168.1.50` or `http://device.local`), Android 9 (API 28) and above blocks cleartext HTTP traffic by default. 

To fix this, allow cleartext traffic in your `AndroidManifest.xml` inside the `<application>` tag:

```xml
<application
    android:usesCleartextTraffic="true"
    android:label="your_app_name" ...>
```

### 5.3 Runtime Permissions (If needed later)
If your future project requires runtime permissions (like Location for scanning Wi-Fi networks, or BLE), use the `permission_handler` Flutter package. The flow looks like this:

```dart
import 'package:permission_handler/permission_handler.dart';

Future<void> requestPermissions() async {
  // Check current status
  var status = await Permission.locationWhenInUse.status;
  
  if (status.isDenied) {
    // Show a dialog explaining WHY you need the permission before requesting
    // ... showCustomDialog() ...
    
    // Request permission (triggers Android system popup)
    status = await Permission.locationWhenInUse.request();
  }
  
  if (status.isPermanentlyDenied) {
    // Send user to Android settings
    openAppSettings();
  }
}
```

## 6. Summary for your AI Agent

If you provide this document to another AI agent, instruct it to:
1. Setup an ESP8266 sketch using `ESP8266WiFi.h`, `Firebase_ESP_Client.h` (for RTDB), and `ESP8266WebServer.h` (for HTTP). Include logic for Firebase OnDisconnect for connection status.
2. Create a Flutter app that executes the dual-tier waterfall logic, writes commands directly to Firebase RTDB, reads analytics from Firebase, and displays a persistent foreground notification whenever the pump is ON.
