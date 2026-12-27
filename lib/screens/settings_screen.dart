import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../providers/app_provider.dart';
import '../widgets/ui.dart';
import 'notification_settings_screen.dart';
import 'profile_screen.dart';
import 'calendar_screen.dart';
import 'ai_assistant_screen.dart';

class SettingsScreen extends StatelessWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    return Scaffold(
      appBar: AppBar(title: const Text('Settings')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        InfoCard(child: Column(children: [
          ListTile(leading: const Icon(Icons.person_outline), title: const Text('Profile'), subtitle: Text(app.profile.name.isEmpty ? 'Add your name and details' : app.profile.name),
            trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const ProfileScreen()))),
          const Divider(height: 0),
          ListTile(leading: const Icon(Icons.notifications_outlined), title: const Text('Notifications & alarms'), subtitle: const Text('Sound, vibration, snooze, permissions'),
            trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const NotificationSettingsScreen()))),
          const Divider(height: 0),
          ListTile(leading: const Icon(Icons.calendar_month_outlined), title: const Text('Calendar view'), subtitle: const Text('See doses by date'),
            trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const CalendarScreen()))),
          const Divider(height: 0),
          ListTile(leading: const Icon(Icons.auto_awesome_outlined), title: const Text('AI Assistant'), subtitle: const Text('Gemini-powered help for schedule & adherence'),
            trailing: const Icon(Icons.chevron_right), onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiAssistantScreen()))),
        ])),
        const SizedBox(height: 16),
        InfoCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Padding(padding: const EdgeInsets.fromLTRB(16, 16, 16, 4), child: Text('Appearance', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700))),
          RadioListTile<String>(value: 'system', groupValue: app.themeMode, title: const Text('System default'), onChanged: (v)=>app.setThemeMode(v!)),
          RadioListTile<String>(value: 'light', groupValue: app.themeMode, title: const Text('Light'), onChanged: (v)=>app.setThemeMode(v!)),
          RadioListTile<String>(value: 'dark', groupValue: app.themeMode, title: const Text('Dark'), onChanged: (v)=>app.setThemeMode(v!)),
        ])),
        const SizedBox(height: 16),
        InfoCard(child: Column(children: [
          ListTile(leading: const Icon(Icons.info_outline), title: const Text('About MediRemind'), subtitle: const Text('Version 1.0.0'),
            onTap: () => showAboutDialog(context: context, applicationName: 'MediRemind', applicationVersion: '1.0.0',
              applicationIcon: const Icon(Icons.medication_rounded, size: 40, color: Color(0xFF2E7D6B)),
              children: const [Text('MediRemind is an offline medicine reminder and health tracker built with Flutter. It helps you schedule medicines, receive reminders, and track your dose history.')])),
          const Divider(height: 0),
          const ListTile(leading: Icon(Icons.school_outlined), title: Text('Project'), subtitle: Text('BSCS Mobile Application Development – Semester Project')),
        ])),
      ]),
    );
  }
}
