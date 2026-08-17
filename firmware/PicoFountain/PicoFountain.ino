#include <ESP8266WiFi.h>
#include <ESP8266WebServer.h>
#include <Firebase_ESP_Client.h>
#include "addons/TokenHelper.h"
#include "addons/RTDBHelper.h"

// --- Configuration ---
const char* WIFI_SSID = "REDACTED_SSID";
const char* WIFI_PASSWORD = "REDACTED_WIFI_PASS";
#define API_KEY "REDACTED_API_KEY"
#define DATABASE_URL "https://pico-fountain-default-rtdb.firebaseio.com/" 
const String SECRET_PIN = "REDACTED_PIN";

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
unsigned long lastTick = 0;

void setup() {
  Serial.begin(115200);
  pinMode(PUMP_RELAY_PIN, OUTPUT);
  pinMode(DPDT_SWITCH_PIN, INPUT_PULLUP);
  
  digitalWrite(PUMP_RELAY_PIN, LOW); // Off by default
  lastSwitchState = digitalRead(DPDT_SWITCH_PIN);
  currentPumpState = false;
  
  WiFi.begin(WIFI_SSID, WIFI_PASSWORD);
  while (WiFi.status() != WL_CONNECTED) { delay(500); }
  
  // Tier 1: Local HTTP
  server.on("/command", HTTP_POST, handleCommand);
  server.begin();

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
    digitalWrite(PUMP_RELAY_PIN, state ? HIGH : LOW);
    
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
  if (!server.hasArg("plain")) return;
  String body = server.arg("plain");
  
  if (body.indexOf("\"pin\":\"" + SECRET_PIN + "\"") == -1) {
    server.send(401, "application/json", "{\"status\":\"error\"}");
    return;
  }
  
  if (body.indexOf("\"command\":\"TURN_ON\"") != -1) setPumpState(true);
  else if (body.indexOf("\"command\":\"TURN_OFF\"") != -1) setPumpState(false);
  
  server.send(200, "application/json", "{\"status\":\"success\"}");
}

void publishTelemetry() {
  if (Firebase.ready()) {
    FirebaseJson json;
    json.set("pump_state", currentPumpState ? "ON" : "OFF");
    json.set("uptime_seconds", uptimeSeconds);
    Firebase.RTDB.setJSON(&fbdo, "device/telemetry", &json);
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
       FirebaseJson json;
       json.setJsonData(stream.jsonString());
       
       FirebaseJsonData pinData;
       FirebaseJsonData cmdData;
       json.get(pinData, "pin");
       json.get(cmdData, "command");
       
       if (pinData.stringValue == SECRET_PIN) {
          if (cmdData.stringValue == "TURN_ON") setPumpState(true);
          else if (cmdData.stringValue == "TURN_OFF") setPumpState(false);
       }
    }
  }

  // Analytics Uptime tracking
  if (millis() - lastTick >= 1000) {
    lastTick = millis();
    if (currentPumpState) {
      uptimeSeconds++;
      if (uptimeSeconds % 5 == 0) publishTelemetry();
    }
  }
}
