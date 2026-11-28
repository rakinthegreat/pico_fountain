#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
#include <Firebase_ESP_Client.h>
#include "addons/TokenHelper.h"
#include "addons/RTDBHelper.h"

#include "secrets.h"
/*
const char* WIFI_SSID = 
const char* WIFI_PASSWORD = 
#define API_KEY API_KEY
#define DATABASE_URL DATABASE_URL
const String SECRET_PIN = "";
*/

// --- Hardware Pins ---
const int PUMP_RELAY_PIN = 5; // D1
const int DPDT_SWITCH_PIN = 4; // D2

ESP8266WebServer server(80);
FirebaseData fbdo;
FirebaseAuth auth;
FirebaseConfig config;
FirebaseData stream; // For listening to commands

bool currentPumpState = false;
bool lastSwitchState = false;
unsigned long uptimeSeconds = 0;
unsigned long idleSeconds = 0;
int heartbeat = 0;
unsigned long lastTick = 0;

void setup() {
  Serial.begin(115200);
  // Open-drain control for 5V LOW-level trigger relay powered from 5V (VV/VIN):
  // INPUT (high-impedance) = OFF (avoids 3.3V HIGH keeping a 5V relay stuck ON)
  // OUTPUT + LOW = ON (sinks IN to GND for full 5V coil activation)
  pinMode(PUMP_RELAY_PIN, INPUT); // Off by default
  pinMode(DPDT_SWITCH_PIN, INPUT_PULLUP);
  lastSwitchState = digitalRead(DPDT_SWITCH_PIN);
  currentPumpState = false;
  
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) { delay(500); }
  
  // Tier 1: Local HTTP
  // Set up HTTP server routes
  server.on("/command", handleCommand);
  
  // Ping endpoint for rapid local subnet scanning
  server.on("/ping", HTTP_GET, []() {
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.send(200, "text/plain", "PicoFountain");
  });
  
  // CORS Preflight for ping
  server.on("/ping", HTTP_OPTIONS, []() {
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.sendHeader("Access-Control-Allow-Headers", "Content-Type");
    server.send(204);
  });

  server.begin();
  Serial.println("HTTP server started");

  // Tier 2: Firebase RTDB
  config.api_key = API_KEY;
  config.database_url = DATABASE_URL;
  
  // Required for proper Firebase Auth token generation
  config.token_status_callback = tokenStatusCallback;

  // The RX buffer must be at least 4096 bytes to receive Firebase's SSL certificates without timing out.
  fbdo.setBSSLBufferSize(4096, 1024);
  stream.setBSSLBufferSize(4096, 1024);

  // Assign the Email and Password that were registered on the first run.
  // The library will automatically use these to sign in and generate the token.
  auth.user.email = "device@picofountain.com";
  auth.user.password = "pico123456";

  Firebase.begin(&config, &auth);
  Firebase.reconnectWiFi(true);

  // Connection Tracking (Heartbeat equivalent)
  Firebase.RTDB.setBool(&fbdo, "device/status/connected", true);

  // Start listening to cloud commands
  Firebase.RTDB.beginStream(&stream, "device/command");
}

void setPumpState(bool state) {
  if (currentPumpState != state) {
    currentPumpState = state;
    // Open-drain control for 5V LOW-level trigger relay:
    if (state) {
      pinMode(PUMP_RELAY_PIN, OUTPUT);
      digitalWrite(PUMP_RELAY_PIN, LOW);  // Sink to GND -> ON
    } else {
      pinMode(PUMP_RELAY_PIN, INPUT);     // High-Z float -> OFF
    }
    
    if (state) {
      uptimeSeconds = 0;
    } else {
      // Pump is turning off, log the session to history
      if (Firebase.ready() && uptimeSeconds > 0) {
        FirebaseJson json;
        json.set("duration", uptimeSeconds);
        json.set("timestamp/.sv", "timestamp"); // Server-side timestamp
        Firebase.RTDB.pushJSON(&fbdo, "device/history", &json);
      }
    }
    
    publishTelemetry();
  }
}

void handleCommand() {
  // Handle CORS Preflight request for Web Browsers (Chrome)
  if (server.method() == HTTP_OPTIONS) {
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.sendHeader("Access-Control-Allow-Headers", "Content-Type");
    server.send(204);
    return;
  }

  if (server.method() != HTTP_POST) {
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.send(405, "text/plain", "Method Not Allowed");
    return;
  }
  
  String body = server.arg("plain");
  
  // Basic security check (Not secure, but works for local network)
  if (body.indexOf("\"pin\":\"" + SECRET_PIN + "\"") == -1) {
    server.sendHeader("Access-Control-Allow-Origin", "*");
    server.send(401, "application/json", "{\"status\":\"error\", \"message\":\"Invalid PIN\"}");
    return;
  }
  
  if (body.indexOf("\"command\":\"TURN_ON\"") != -1) setPumpState(true);
  else if (body.indexOf("\"command\":\"TURN_OFF\"") != -1) setPumpState(false);
  
  server.sendHeader("Access-Control-Allow-Origin", "*");
  server.send(200, "application/json", "{\"status\":\"success\"}");
}

void publishTelemetry() {
  if (Firebase.ready()) {
    FirebaseJson json;
    heartbeat++;
    json.set("pump_state", currentPumpState ? "ON" : "OFF");
    json.set("uptime_seconds", uptimeSeconds);
    json.set("heartbeat", heartbeat);
    json.set("timestamp/.sv", "timestamp"); // Server timestamp!
    Firebase.RTDB.setJSON(&fbdo, "device/telemetry", &json);
    
    // Ensure the Flutter app always knows our latest local IP for Tier 1
    Firebase.RTDB.setString(&fbdo, "device/status/local_ip", WiFi.localIP().toString());
  }
}

void loop() {
  server.handleClient(); // Tier 1
  
  // Hardware Override
  bool switchState = digitalRead(DPDT_SWITCH_PIN);
  if (switchState != lastSwitchState) {
    delay(50); // debounce
    if (digitalRead(DPDT_SWITCH_PIN) == switchState) {
      lastSwitchState = switchState;
      
      // Only toggle the pump when the button is PRESSED down (transition to LOW).
      // Releasing the button will do nothing.
      if (switchState == LOW) {
        setPumpState(!currentPumpState); // Toggle state
      }
    }
  }

  // Firebase Stream (Tier 2 commands)
  if (Firebase.ready() && Firebase.RTDB.readStream(&stream)) {
    if (stream.streamTimeout()) {
       Serial.println("Stream timeout, reconnecting...");
    } else if (stream.streamAvailable()) {
       Serial.println("--- Incoming Firebase Command ---");
       String eventType = stream.eventType();
       String dataPath = stream.dataPath();
       String dataType = stream.dataType();
       String payload = stream.jsonString();
       
       Serial.println("Event Type: " + eventType);
       Serial.println("Data Path: " + dataPath);
       Serial.println("Data Type: " + dataType);
       Serial.println("Payload: " + payload);
       
       if (dataType == "json") {
           FirebaseJson json;
           json.setJsonData(payload);
           
           FirebaseJsonData pinData;
           FirebaseJsonData cmdData;
           json.get(pinData, "pin");
           json.get(cmdData, "command");
           
           if (pinData.stringValue == SECRET_PIN) {
              if (cmdData.stringValue == "TURN_ON") setPumpState(true);
              else if (cmdData.stringValue == "TURN_OFF") setPumpState(false);
           }
       } else if (dataType == "string" && dataPath == "/command") {
           // Firebase stream optimization sent just the updated command as a string delta.
           // Since Firebase rules only allow the authenticated app to write here, it's safe.
           String cmd = payload;
           cmd.replace("\"", ""); // Remove quotes
           if (cmd == "TURN_ON") setPumpState(true);
           else if (cmd == "TURN_OFF") setPumpState(false);
       }
    }
  }

  // Analytics Uptime tracking and Heartbeat
  if (millis() - lastTick >= 1000) {
    lastTick = millis();
    if (currentPumpState) {
      uptimeSeconds++;
      if (uptimeSeconds >= 300) { // 5-minute auto turn-off safety
        Serial.println("Auto turn-off triggered (5 minute limit reached)");
        setPumpState(false);
      } else if (uptimeSeconds % 5 == 0) {
        publishTelemetry();
      }
    } else {
      idleSeconds++;
      if (idleSeconds % 15 == 0) {
        publishTelemetry(); // Heartbeat every 15s when off
      }
    }
  }
}
