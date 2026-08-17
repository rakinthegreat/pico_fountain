# Pico Fountain - Wiring Guide

This guide explains how to connect your ESP8266 (NodeMCU/Wemos D1 Mini) to the Relay Module, the Submersible Pump, and your 6-pin DPDT Switch.

## 1. ESP8266 Pinout Reference
Based on our firmware configuration (`PicoFountain.ino`), we are using the following pins:
- **D1 (GPIO 5)**: Output to control the Pump Relay.
- **D2 (GPIO 4)**: Input to read the physical DPDT Switch.
- **3V3 / 5V (VIN)**: Power out to the Relay module logic.
- **GND**: Common Ground.

---

## 2. Wiring the Relay Module
Your submersible pump draws too much current to be powered directly by the ESP8266. We use a Relay Module as a bridge.

### Relay to ESP8266:
| Relay Pin | ESP8266 Pin | Description |
| :--- | :--- | :--- |
| **VCC** / **DC+** | **3V3** or **5V (VIN)** | Powers the relay logic. (Check if your relay is a 3.3V or 5V relay). |
| **GND** / **DC-** | **GND** | Common ground. |
| **IN** / **SIG** | **D1** | The control signal from the ESP8266. |

### Relay to Pump & Power Supply:
1. Cut the positive (Red) wire of your pump's power supply.
2. Connect the power supply side of the Red wire to the **COM (Common)** terminal on the Relay.
3. Connect the pump side of the Red wire to the **NO (Normally Open)** terminal on the Relay.
4. Leave the negative (Black) wire unbroken between the power supply and the pump.

*Note: By using the **NO** terminal, the pump stays OFF by default when the system is powered up until the ESP8266 turns it ON.*

---

## 3. Wiring the 6-Pin DPDT Switch
Your 6-pin DPDT (Double Pole Double Throw) switch has two separate columns of 3 pins. For our software-based "smart toggle" logic, we only need to use **one column (3 pins)**. 

Since we enabled `INPUT_PULLUP` on the ESP8266, the pin defaults to `HIGH`. We just need the switch to connect it to `GND`.

1. **Middle Pin (Common):** Connect this to **D2** on the ESP8266.
2. **Top or Bottom Pin:** Connect this to **GND** on the ESP8266.
3. **Other Pins:** Leave them completely disconnected.

### How it works:
When you flip the switch, it either connects **D2** to **GND** (reading LOW) or disconnects it (reading HIGH). The ESP8266 detects this change and instantly toggles the pump state in software, perfectly syncing with your Firebase app!

---

> [!WARNING]  
> **Power Supply Note**
> If your submersible pump is 12V, **DO NOT** power it from the ESP8266. You must use a separate 12V power supply for the pump, and route its positive wire through the Relay. The ESP8266 should be powered via its USB port or a separate 3.3V/5V source. Ensure the grounds are NOT mixed if using high voltages, though for low-voltage DC (5V/12V), sharing ground is fine.
