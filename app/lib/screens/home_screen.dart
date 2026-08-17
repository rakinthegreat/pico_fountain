import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:universal_html/html.dart' as html;
import 'package:flutter/foundation.dart';
import '../services/analytics_service.dart';
import '../services/iot_service.dart';
import '../services/theme_service.dart';
import '../theme/app_theme.dart';
import '../widgets/neumorphic_container.dart';
import '../widgets/neumorphic_button.dart';

class HomeScreen extends StatefulWidget {
  const HomeScreen({super.key});

  @override
  State<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends State<HomeScreen> {
  final ScrollController _scrollController = ScrollController();
  bool _showBackToTopButton = false;

  @override
  void initState() {
    super.initState();
    _scrollController.addListener(() {
      if (_scrollController.hasClients) {
        if (_scrollController.offset >= 300 && !_showBackToTopButton) {
          setState(() => _showBackToTopButton = true);
        } else if (_scrollController.offset < 300 && _showBackToTopButton) {
          setState(() => _showBackToTopButton = false);
        }
      }
    });
  }

  @override
  void dispose() {
    _scrollController.dispose();
    super.dispose();
  }

  void _scrollToTop() {
    _scrollController.animateTo(
      0,
      duration: const Duration(milliseconds: 500),
      curve: Curves.easeInOut,
    );
  }

  void _showResetHistoryDialog(
    BuildContext context,
    AnalyticsService analytics,
  ) {
    final TextEditingController pinController = TextEditingController();
    bool isError = false;

    showDialog(
      context: context,
      builder: (ctx) {
        return StatefulBuilder(
          builder: (context, setState) {
            return AlertDialog(
              backgroundColor: Theme.of(context).scaffoldBackgroundColor,
              shape: RoundedRectangleBorder(
                borderRadius: BorderRadius.circular(20),
              ),
              title: Text(
                'Reset History',
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
              ),
              content: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'Enter Reset PIN to permanently delete all session history.',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                  const SizedBox(height: 20),
                  TextField(
                    controller: pinController,
                    obscureText: true,
                    keyboardType: TextInputType.number,
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                    decoration: InputDecoration(
                      hintText: 'PIN',
                      hintStyle: TextStyle(
                        color: Theme.of(
                          context,
                        ).textTheme.bodySmall?.color?.withOpacity(0.5),
                      ),
                      errorText: isError ? 'Incorrect PIN' : null,
                      filled: true,
                      fillColor: Theme.of(context).cardColor,
                      border: OutlineInputBorder(
                        borderRadius: BorderRadius.circular(12),
                        borderSide: BorderSide.none,
                      ),
                    ),
                  ),
                ],
              ),
              actions: [
                TextButton(
                  onPressed: () => Navigator.of(ctx).pop(),
                  child: Text(
                    'Cancel',
                    style: TextStyle(
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                  ),
                ),
                TextButton(
                  onPressed: () async {
                    final success = await analytics.verifyAndClearHistory(
                      pinController.text.trim(),
                    );
                    if (success) {
                      if (context.mounted) Navigator.of(ctx).pop();
                    } else {
                      setState(() => isError = true);
                    }
                  },
                  child: const Text(
                    'Reset',
                    style: TextStyle(color: Colors.red),
                  ),
                ),
              ],
            );
          },
        );
      },
    );
  }

  void _showChangePinDialog(BuildContext context) {
    final TextEditingController pinController = TextEditingController();

    showDialog(
      context: context,
      builder: (ctx) {
        return AlertDialog(
          backgroundColor: Theme.of(context).scaffoldBackgroundColor,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(20),
          ),
          title: Text(
            'Change PIN',
            style: TextStyle(
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          content: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                'Enter the new communication PIN for your hardware.',
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
              const SizedBox(height: 20),
              TextField(
                controller: pinController,
                obscureText: true,
                keyboardType: TextInputType.number,
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodyLarge?.color,
                ),
                decoration: InputDecoration(
                  hintText: 'New PIN',
                  hintStyle: TextStyle(
                    color: Theme.of(
                      context,
                    ).textTheme.bodySmall?.color?.withOpacity(0.5),
                  ),
                  filled: true,
                  fillColor: Theme.of(context).cardColor,
                  border: OutlineInputBorder(
                    borderRadius: BorderRadius.circular(12),
                    borderSide: BorderSide.none,
                  ),
                ),
              ),
            ],
          ),
          actions: [
            TextButton(
              onPressed: () => Navigator.of(ctx).pop(),
              child: Text(
                'Cancel',
                style: TextStyle(
                  color: Theme.of(context).textTheme.bodySmall?.color,
                ),
              ),
            ),
            TextButton(
              onPressed: () async {
                final pin = pinController.text.trim();
                if (pin.isNotEmpty) {
                  final prefs = await SharedPreferences.getInstance();
                  await prefs.setString('COMM_PIN', pin);
                  if (context.mounted) {
                    Navigator.of(ctx).pop();
                    ScaffoldMessenger.of(context).showSnackBar(
                      const SnackBar(
                        content: Text('Communication PIN updated'),
                      ),
                    );
                  }
                }
              },
              child: const Text(
                'Save',
                style: TextStyle(color: AppTheme.accentOn),
              ),
            ),
          ],
        );
      },
    );
  }

  @override
  Widget build(BuildContext context) {
    final analytics = Provider.of<AnalyticsService>(context);
    final themeService = Provider.of<ThemeService>(context);

    return Scaffold(
      floatingActionButton: _showBackToTopButton
          ? NeumorphicButton(
              size: 60,
              onTap: _scrollToTop,
              child: Icon(Icons.arrow_upward, color: AppTheme.accentOn),
            )
          : null,
      body: SafeArea(
        child: SingleChildScrollView(
          controller: _scrollController,
          child: Column(
            children: [
              // Header Row
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 20, 16, 20),
                child: Row(
                  children: [
                    Expanded(
                      child: Text(
                        'pico fountain',
                        style: GoogleFonts.pacifico(
                          fontSize: 28,
                          color: Theme.of(context).textTheme.bodyLarge?.color,
                        ),
                      ),
                    ),
                    Tooltip(
                      message: analytics.isDeviceConnected
                          ? 'Hardware connected'
                          : 'Hardware offline',
                      child: Icon(
                        analytics.isDeviceConnected
                            ? Icons.wifi
                            : Icons.wifi_off,
                        color: analytics.isDeviceConnected
                            ? AppTheme.accentOn
                            : Colors.red,
                        size: 24,
                      ),
                    ),
                    const SizedBox(width: 8),
                    IconButton(
                      icon: const Icon(Icons.settings),
                      onPressed: () => _showChangePinDialog(context),
                      color: Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    IconButton(
                      icon: Icon(
                        themeService.isDarkMode
                            ? Icons.light_mode
                            : Icons.dark_mode,
                      ),
                      onPressed: () => themeService.toggleTheme(),
                      color: Theme.of(context).textTheme.bodyLarge?.color,
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 20),

              // Middle Section: Analytics Cards
              Padding(
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Row(
                  children: [
                    Expanded(
                      child: _buildStatCard(
                        context,
                        'Total Cycles',
                        '${analytics.totalCycles}',
                      ),
                    ),
                    const SizedBox(width: 20),
                    Expanded(
                      child: _buildStatCard(
                        context,
                        'Total Uptime',
                        '${analytics.historicalUptimeSeconds}s',
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),

              // Session Uptime
              Text(
                analytics.isPumpOn
                    ? 'Live Session: ${analytics.uptimeSeconds}s'
                    : (analytics.sessionHistory.isNotEmpty
                          ? 'Last Session: ${analytics.sessionHistory.first.duration}s'
                          : 'No previous sessions'),
                style: TextStyle(
                  color: analytics.isPumpOn
                      ? AppTheme.accentOn
                      : Theme.of(context).textTheme.bodySmall?.color,
                  fontWeight: analytics.isPumpOn
                      ? FontWeight.bold
                      : FontWeight.normal,
                  fontSize: 16,
                ),
              ),

              const SizedBox(height: 20),

              // Center Section: Main Control
              NeumorphicButton(
                size: 200,
                isToggleActive: analytics.isPumpOn,
                onTap: () async {
                  String command = analytics.isPumpOn ? 'TURN_OFF' : 'TURN_ON';
                  String? error = await IotService.sendCommand(
                    command,
                    analytics,
                  );
                  if (error != null && context.mounted) {
                    ScaffoldMessenger.of(context).showSnackBar(
                      SnackBar(
                        content: Text(error),
                        backgroundColor: Colors.redAccent,
                      ),
                    );
                  }
                },
                child: Column(
                  mainAxisAlignment: MainAxisAlignment.center,
                  children: [
                    Icon(
                      Icons.power_settings_new,
                      size: 60,
                      color: analytics.isPumpOn
                          ? AppTheme.accentOn
                          : Theme.of(context).textTheme.bodySmall?.color,
                    ),
                    const SizedBox(height: 10),
                    Text(
                      analytics.isPumpOn ? 'ACTIVE' : 'STANDBY',
                      style: TextStyle(
                        fontSize: 18,
                        fontWeight: FontWeight.bold,
                        letterSpacing: 2,
                        color: analytics.isPumpOn
                            ? AppTheme.accentOn
                            : Theme.of(context).textTheme.bodySmall?.color,
                      ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 16),

              Text(
                'Last Route: ${analytics.lastConnectionMethod}',
                style: TextStyle(
                  fontSize: 12,
                  color: Theme.of(context).textTheme.bodySmall?.color,
                  fontStyle: FontStyle.italic,
                ),
              ),

              const SizedBox(height: 40),

              if (kIsWeb && defaultTargetPlatform == TargetPlatform.android) ...[
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 24.0),
                  child: GestureDetector(
                    onTap: () {
                      html.AnchorElement(
                          href:
                              'https://github.com/rakinthegreat/pico_fountain/releases/latest/download/app-release.apk',
                        )
                        ..setAttribute('download', 'app-release.apk')
                        ..click();
                    },
                    child: NeumorphicContainer(
                      padding: const EdgeInsets.symmetric(vertical: 16),
                      borderRadius: 16,
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const Icon(Icons.android, color: AppTheme.accentOn),
                          const SizedBox(width: 12),
                          Text(
                            'Download Android App',
                            style: TextStyle(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                              color: Theme.of(
                                context,
                              ).textTheme.bodyLarge?.color,
                            ),
                          ),
                        ],
                      ),
                    ),
                  ),
                ),
                const SizedBox(height: 40),
              ],

              // History Section
              Container(
                width: double.infinity,
                padding: const EdgeInsets.symmetric(horizontal: 24.0),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text(
                          'Session History',
                          style: TextStyle(
                            fontSize: 18,
                            fontWeight: FontWeight.bold,
                            color: Theme.of(context).textTheme.bodyLarge?.color,
                          ),
                        ),
                        IconButton(
                          icon: Icon(
                            Icons.delete_outline,
                            color: Theme.of(context).textTheme.bodySmall?.color,
                          ),
                          onPressed: () =>
                              _showResetHistoryDialog(context, analytics),
                        ),
                      ],
                    ),
                    const SizedBox(height: 12),
                    NeumorphicContainer(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 20,
                        vertical: 10,
                      ),
                      borderRadius: 16,
                      child: analytics.sessionHistory.isEmpty
                          ? Padding(
                              padding: const EdgeInsets.symmetric(
                                vertical: 20.0,
                              ),
                              child: Center(
                                child: Text(
                                  'No session history available.',
                                  style: TextStyle(
                                    fontStyle: FontStyle.italic,
                                    color: Theme.of(
                                      context,
                                    ).textTheme.bodySmall?.color,
                                  ),
                                ),
                              ),
                            )
                          : ListView.separated(
                              shrinkWrap: true,
                              physics: const NeverScrollableScrollPhysics(),
                              itemCount: analytics.sessionHistory.length,
                              separatorBuilder: (context, index) => Divider(
                                color: Theme.of(
                                  context,
                                ).textTheme.bodySmall?.color?.withOpacity(0.2),
                                height: 24,
                              ),
                              itemBuilder: (context, index) {
                                final session = analytics.sessionHistory[index];
                                final date =
                                    DateTime.fromMillisecondsSinceEpoch(
                                      session.startTime,
                                    );
                                const months = [
                                  'Jan',
                                  'Feb',
                                  'Mar',
                                  'Apr',
                                  'May',
                                  'Jun',
                                  'Jul',
                                  'Aug',
                                  'Sep',
                                  'Oct',
                                  'Nov',
                                  'Dec',
                                ];
                                final dateString =
                                    '${months[date.month - 1]} ${date.day.toString().padLeft(2, '0')}, ${date.year} - ${date.hour.toString().padLeft(2, '0')}:${date.minute.toString().padLeft(2, '0')}';
                                return Padding(
                                  padding: const EdgeInsets.symmetric(
                                    vertical: 4.0,
                                  ),
                                  child: Row(
                                    mainAxisAlignment:
                                        MainAxisAlignment.spaceBetween,
                                    children: [
                                      Text(
                                        dateString,
                                        style: TextStyle(
                                          color: Theme.of(
                                            context,
                                          ).textTheme.bodyLarge?.color,
                                        ),
                                      ),
                                      Text(
                                        '${session.duration}s',
                                        style: TextStyle(
                                          fontWeight: FontWeight.bold,
                                          color: AppTheme.accentOn,
                                        ),
                                      ),
                                    ],
                                  ),
                                );
                              },
                            ),
                    ),
                  ],
                ),
              ),

              const SizedBox(height: 40),
            ],
          ),
        ),
      ),
    );
  }

  Widget _buildStatCard(BuildContext context, String label, String value) {
    return NeumorphicContainer(
      padding: const EdgeInsets.symmetric(vertical: 20),
      borderRadius: 20,
      child: Column(
        children: [
          Text(
            value,
            style: TextStyle(
              fontSize: 24,
              fontWeight: FontWeight.bold,
              color: Theme.of(context).textTheme.bodyLarge?.color,
            ),
          ),
          const SizedBox(height: 4),
          Text(
            label,
            style: TextStyle(
              fontSize: 12,
              color: Theme.of(context).textTheme.bodySmall?.color,
            ),
          ),
        ],
      ),
    );
  }
}
