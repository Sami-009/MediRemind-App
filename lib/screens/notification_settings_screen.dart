import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:permission_handler/permission_handler.dart';
import 'package:android_intent_plus/android_intent.dart';
import '../providers/app_provider.dart';
import '../widgets/ui.dart';

class NotificationSettingsScreen extends StatefulWidget {
  const NotificationSettingsScreen({super.key});
  @override
  State<NotificationSettingsScreen> createState() => _NotificationSettingsScreenState();
}

class _NotificationSettingsScreenState extends State<NotificationSettingsScreen> {
  bool? notifGranted;
  bool? exactGranted;

  @override
  void initState() { super.initState(); _refresh(); }

  Future<void> _refresh() async {
    final n = await Permission.notification.status;
    final e = await Permission.scheduleExactAlarm.status;
    if (!mounted) return;
    setState(() { notifGranted = n.isGranted; exactGranted = e.isGranted; });
  }

  Future<void> _requestNotifications() async {
    final s = await Permission.notification.request();
    if (s.isPermanentlyDenied) await openAppSettings();
    await _refresh();
  }

  Future<void> _requestExactAlarm() async {
    final s = await Permission.scheduleExactAlarm.request();
    if (!s.isGranted) {
      try {
        const intent = AndroidIntent(action: 'android.settings.REQUEST_SCHEDULE_EXACT_ALARM');
        await intent.launch();
      } catch (_) {}
    }
    await _refresh();
  }

  Future<void> _openFullScreenSettings() async {
    try {
      // Android 14+ full screen intent special access
      const intent = AndroidIntent(action: 'android.settings.MANAGE_APP_USE_FULL_SCREEN_INTENT');
      await intent.launch();
    } catch (_) {
      await openAppSettings();
    }
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Notifications & alarms')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        InfoCard(child: Column(children: [
          SwitchListTile(title: const Text('Enable reminders'), subtitle: const Text('Turn medicine reminders on or off'),
            value: app.notificationsEnabled, onChanged: (v) => app.setNotificationsEnabled(v)),
          const Divider(height: 0),
          SwitchListTile(title: const Text('Sound'), subtitle: const Text('Play sound for reminders'),
            value: app.soundEnabled, onChanged: (v) => app.setSoundEnabled(v)),
          const Divider(height: 0),
          SwitchListTile(title: const Text('Vibration'), subtitle: const Text('Vibrate on reminders'),
            value: app.vibrationEnabled, onChanged: (v) => app.setVibrationEnabled(v)),
          const Divider(height: 0),
          SwitchListTile(title: const Text('Full-screen alarm alert'), subtitle: const Text('Show high-priority alarm-style reminder'),
            value: app.fullScreenEnabled, onChanged: (v) => app.setFullScreenEnabled(v)),
        ])),
        const SizedBox(height: 16),
        InfoCard(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Snooze duration', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, children: [5,10,15].map((m) => ChoiceChip(label: Text('$m min'), selected: app.snoozeMinutes == m, onSelected: (_) => app.setSnoozeMinutes(m))).toList()),
        ]))),
        const SizedBox(height: 16),
        InfoCard(child: Column(children: [
          ListTile(leading: Icon(notifGranted == true ? Icons.check_circle : Icons.notifications_active_outlined, color: notifGranted == true ? Colors.green : null),
            title: const Text('Notification permission'), subtitle: Text(notifGranted == true ? 'Granted' : 'Needed for reminders'),
            trailing: TextButton(onPressed: _requestNotifications, child: const Text('Allow'))),
          const Divider(height: 0),
          ListTile(leading: Icon(exactGranted == true ? Icons.check_circle : Icons.alarm_outlined, color: exactGranted == true ? Colors.green : null),
            title: const Text('Exact alarm permission'), subtitle: Text(exactGranted == true ? 'Granted' : 'Needed for on-time alarms'),
            trailing: TextButton(onPressed: _requestExactAlarm, child: const Text('Allow'))),
          const Divider(height: 0),
          ListTile(leading: const Icon(Icons.open_in_new), title: const Text('Full-screen intent setting'), subtitle: const Text('Open system setting (Android 14+)'),
            trailing: TextButton(onPressed: _openFullScreenSettings, child: const Text('Open'))),
          const Divider(height: 0),
          ListTile(leading: const Icon(Icons.settings_outlined), title: const Text('App notification settings'), subtitle: const Text('Open system notification settings'),
            trailing: TextButton(onPressed: openAppSettings, child: const Text('Open'))),
        ])),
        const SizedBox(height: 12),
        const Text('Tip: If reminders are late or missing, allow exact alarms and disable battery optimization for MediRemind.', style: TextStyle(color: Colors.grey)),
      ]),
    );
  }
}
