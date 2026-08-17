import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../services/analytics_service.dart';
import '../services/iot_service.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsService>(context);

    return Scaffold(
      appBar: AppBar(
        title: const Text('Pico Fountain Dashboard', style: TextStyle(fontWeight: FontWeight.bold)),
        backgroundColor: Colors.transparent,
        elevation: 0,
        actions: [
          Padding(
            padding: const EdgeInsets.only(right: 20.0),
            child: Row(
              children: [
                Text(analytics.isDeviceConnected ? "Connected" : "Offline", style: TextStyle(color: analytics.isDeviceConnected ? Colors.green : Colors.red)),
                const SizedBox(width: 8),
                Icon(
                  analytics.isDeviceConnected ? Icons.wifi : Icons.wifi_off,
                  color: analytics.isDeviceConnected ? Colors.green : Colors.red,
                ),
              ],
            ),
          ),
        ],
      ),
      body: Center(
        child: Column(
          mainAxisAlignment: MainAxisAlignment.center,
          children: [
            // Status Text
            Text(
              analytics.isPumpOn ? 'ACTIVE' : 'STANDBY',
              style: TextStyle(
                fontSize: 32,
                letterSpacing: 2,
                fontWeight: FontWeight.w900,
                color: analytics.isPumpOn ? Colors.blueAccent : Colors.grey[700],
              ),
            ),
            const SizedBox(height: 8),
            Text(
              'Session Uptime: ${analytics.uptimeSeconds}s',
              style: const TextStyle(fontSize: 16, color: Colors.grey),
            ),
            const SizedBox(height: 20),

            // Analytics Row
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                _buildStatCard('Total Cycles', '${analytics.totalCycles}'),
                const SizedBox(width: 20),
                _buildStatCard('All-Time Uptime', '${analytics.historicalUptimeSeconds}s'),
              ],
            ),
            
            const SizedBox(height: 12),
            Text(
              'Last Command Route: ${analytics.lastConnectionMethod}',
              style: const TextStyle(fontSize: 14, color: Colors.white54, fontStyle: FontStyle.italic),
            ),
            const SizedBox(height: 35),

            // Main Control Button
            GestureDetector(
              onTap: () async {
                String command = analytics.isPumpOn ? 'TURN_OFF' : 'TURN_ON';
                String? error = await IotService.sendCommand(command, analytics);
                if (error != null && context.mounted) {
                  ScaffoldMessenger.of(context).showSnackBar(
                    SnackBar(content: Text(error), backgroundColor: Colors.redAccent),
                  );
                }
              },
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 300),
                width: 220,
                height: 220,
                decoration: BoxDecoration(
                  shape: BoxShape.circle,
                  color: analytics.isPumpOn ? Colors.redAccent : Colors.blueAccent,
                  boxShadow: [
                    BoxShadow(
                      color: (analytics.isPumpOn ? Colors.redAccent : Colors.blueAccent).withOpacity(0.4),
                      blurRadius: 30,
                      spreadRadius: 10,
                    ),
                    BoxShadow(
                      color: Colors.black.withOpacity(0.5),
                      blurRadius: 20,
                      spreadRadius: -5,
                      offset: const Offset(0, 10),
                    )
                  ]
                ),
                child: Center(
                  child: Text(
                    analytics.isPumpOn ? 'STOP' : 'START',
                    style: const TextStyle(
                      fontSize: 36, 
                      color: Colors.white, 
                      fontWeight: FontWeight.bold,
                      letterSpacing: 1.5,
                    ),
                  ),
                ),
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _buildStatCard(String label, String value) {
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
      decoration: BoxDecoration(
        color: Colors.grey[900],
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: Colors.grey[800]!),
      ),
      child: Column(
        children: [
          Text(value, style: const TextStyle(fontSize: 20, fontWeight: FontWeight.bold, color: Colors.white)),
          const SizedBox(height: 4),
          Text(label, style: const TextStyle(fontSize: 12, color: Colors.grey)),
        ],
      ),
    );
  }
}
