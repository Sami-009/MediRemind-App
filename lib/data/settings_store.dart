import 'package:shared_preferences/shared_preferences.dart';
import '../models/profile.dart';

class SettingsStore {
  static const _onboarding = 'onboarding_done';
  static const _theme = 'theme_mode'; // system/light/dark
  static const _notifications = 'notifications_enabled';
  static const _sound = 'sound_enabled';
  static const _vibration = 'vibration_enabled';
  static const _fullScreen = 'full_screen_enabled';
  static const _snooze = 'snooze_minutes';
  static const _name = 'profile_name';
  static const _age = 'profile_age';
  static const _contact = 'profile_contact';
  static const _geminiKey = 'gemini_api_key';

  Future<bool> isOnboardingDone() async => (await SharedPreferences.getInstance()).getBool(_onboarding) ?? false;
  Future<void> setOnboardingDone(bool v) async => (await SharedPreferences.getInstance()).setBool(_onboarding, v);

  Future<String> themeMode() async => (await SharedPreferences.getInstance()).getString(_theme) ?? 'system';
  Future<void> setThemeMode(String v) async => (await SharedPreferences.getInstance()).setString(_theme, v);

  Future<bool> notificationsEnabled() async => (await SharedPreferences.getInstance()).getBool(_notifications) ?? true;
  Future<void> setNotificationsEnabled(bool v) async => (await SharedPreferences.getInstance()).setBool(_notifications, v);
  Future<bool> soundEnabled() async => (await SharedPreferences.getInstance()).getBool(_sound) ?? true;
  Future<void> setSoundEnabled(bool v) async => (await SharedPreferences.getInstance()).setBool(_sound, v);
  Future<bool> vibrationEnabled() async => (await SharedPreferences.getInstance()).getBool(_vibration) ?? true;
  Future<void> setVibrationEnabled(bool v) async => (await SharedPreferences.getInstance()).setBool(_vibration, v);
  Future<bool> fullScreenEnabled() async => (await SharedPreferences.getInstance()).getBool(_fullScreen) ?? true;
  Future<void> setFullScreenEnabled(bool v) async => (await SharedPreferences.getInstance()).setBool(_fullScreen, v);
  Future<int> snoozeMinutes() async => (await SharedPreferences.getInstance()).getInt(_snooze) ?? 10;
  Future<void> setSnoozeMinutes(int v) async => (await SharedPreferences.getInstance()).setInt(_snooze, v);

  Future<UserProfile> profile() async {
    final p = await SharedPreferences.getInstance();
    return UserProfile(name: p.getString(_name) ?? '', age: p.getString(_age) ?? '', emergencyContact: p.getString(_contact) ?? '');
  }
  Future<void> saveProfile(UserProfile profile) async {
    final p = await SharedPreferences.getInstance();
    await p.setString(_name, profile.name);
    await p.setString(_age, profile.age);
    await p.setString(_contact, profile.emergencyContact);
  }

  Future<String> geminiApiKey() async => (await SharedPreferences.getInstance()).getString(_geminiKey) ?? '';
  Future<void> setGeminiApiKey(String v) async => (await SharedPreferences.getInstance()).setString(_geminiKey, v);
}
