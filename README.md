# Pico Fountain ⛲

Pico Fountain is a complete IoT solution for controlling and monitoring a physical water fountain pump using an ESP8266 microcontroller and a cross-platform Flutter application. 

It features both local network (direct HTTP) and cloud-based (Firebase RTDB) control, ensuring you can operate your fountain reliably from anywhere.

## Features

- **Dual-Tier Connectivity**:
  - **Tier 1 (Local)**: Direct HTTP requests for zero-latency control when on the same Wi-Fi network.
  - **Tier 2 (Cloud)**: Firebase Realtime Database fallback for control from anywhere in the world.
- **Hardware Safety**: Built-in 5-minute auto-shutoff killswitch in the firmware prevents the pump from running dry or burning out if the network disconnects.
- **AMOLED Neumorphic UI**: A beautiful, premium Flutter interface with dynamic light and pure AMOLED dark themes.
- **Live Telemetry & Heartbeat**: Real-time monitoring of pump status, connection liveness (35-second heartbeat), and session history.
- **Analytics**: Tracks total cycles and historical uptime.

## Project Structure

- `/app` - The Flutter mobile/web application.
- `/firmware/PicoFountain` - The C++ Arduino firmware for the ESP8266.
- `wiring_guide.md` - Instructions for wiring the ESP8266 to the 5V Relay and switch.

## Hardware Requirements

- ESP8266 (NodeMCU or similar)
- 5V Low-Level Trigger Relay Module
- Submersible Water Pump
- DPDT Switch (Optional manual override)
- 5V Power Supply

*See `wiring_guide.md` for full connection diagrams.*

## Getting Started

### 1. Firmware Setup (ESP8266)
1. Open `firmware/PicoFountain/PicoFountain.ino` in the Arduino IDE.
2. Install the **Firebase ESP Client** library by Mobizt.
3. Update `secrets.h` with your Wi-Fi credentials and Firebase config.
4. Flash the sketch to your ESP8266.

### 2. App Setup (Flutter)
1. Navigate to the `/app` directory: `cd app`
2. Run `flutter pub get` to install dependencies.
3. Ensure you have your Firebase configuration files (`google-services.json` / `firebase_options.dart`) properly placed.
4. Run the app: `flutter run`

## Security

- **Cloud Security**: Firebase RTDB rules restrict write access to the authenticated device account (`device@picofountain.com`).
- **Local Security**: Direct HTTP requests require a matching `COMM_PIN` configured in both the app and firmware.

---
*Built with Flutter, Firebase, and C++.*
