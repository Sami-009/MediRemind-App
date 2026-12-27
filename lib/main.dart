import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'data/app_database.dart';
import 'data/settings_store.dart';
import 'providers/app_provider.dart';
import 'screens/alarm_screen.dart';
import 'services/notification_service.dart';
import 'theme/app_theme.dart';
import 'screens/splash_screen.dart';

void main() async {
  WidgetsFlutterBinding.ensureInitialized();
  final notifications = NotificationService.instance;
  await notifications.init();
  final provider = AppProvider(db: AppDatabase.instance, settings: SettingsStore(), notifications: notifications);
  await provider.load();
  runApp(MediRemindApp(provider: provider));

  // Reschedule reminders in the background so startup stays fast.
  Future.delayed(const Duration(seconds: 2), () => provider.rescheduleAllActive());

  // Open the alarm screen if the app was launched from a full-screen reminder.
  notifications.pendingAlarm.addListener(() => _openAlarm(provider));
  final launchPayload = await notifications.getLaunchPayload();
  if (launchPayload != null) {
    notifications.pendingAlarm.value = launchPayload;
  }
}

void _openAlarm(AppProvider provider) {
  final payload = NotificationService.instance.pendingAlarm.value;
  if (payload == null) return;
  NotificationService.instance.pendingAlarm.value = null;

  void open() {
    final nav = NotificationService.navigatorKey.currentState;
    if (nav == null) {
      // First frame may not have built the navigator yet.
      Future.delayed(const Duration(milliseconds: 300), open);
      return;
    }
    nav.push(MaterialPageRoute(
      builder: (_) => ChangeNotifierProvider.value(
        value: provider,
        child: AlarmScreen(payload: payload),
      ),
      fullscreenDialog: true,
    ));
  }

  WidgetsBinding.instance.addPostFrameCallback((_) => open());
}

class MediRemindApp extends StatelessWidget {
  final AppProvider provider;
  const MediRemindApp({super.key, required this.provider});
  @override
  Widget build(BuildContext context) {
    return ChangeNotifierProvider.value(
      value: provider,
      child: Consumer<AppProvider>(builder: (context, app, _) {
        return MaterialApp(
          title: 'MediRemind',
          debugShowCheckedModeBanner: false,
          navigatorKey: NotificationService.navigatorKey,
          theme: AppTheme.light(),
          darkTheme: AppTheme.dark(),
          themeMode: switch (app.themeMode) { 'light' => ThemeMode.light, 'dark' => ThemeMode.dark, _ => ThemeMode.system },
          home: const SplashScreen(),
        );
      }),
    );
  }
}
