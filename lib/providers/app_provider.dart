import 'package:flutter/material.dart';
import '../data/app_database.dart';
import '../data/settings_store.dart';
import '../models/medicine.dart';
import '../models/dose_history.dart';
import '../models/enums.dart';
import '../models/profile.dart';
import '../services/notification_service.dart';
import '../utils/date_time_utils.dart';

class AppProvider extends ChangeNotifier {
  final AppDatabase db;
  final SettingsStore settings;
  final NotificationService notifications;

  AppProvider({required this.db, required this.settings, required this.notifications});

  bool loading = true;
  bool onboardingDone = false;
  String themeMode = 'system';
  bool notificationsEnabled = true;
  bool soundEnabled = true;
  bool vibrationEnabled = true;
  bool fullScreenEnabled = true;
  int snoozeMinutes = 10;
  UserProfile profile = const UserProfile();
  String geminiApiKey = '';

  List<Medicine> medicines = [];
  List<ScheduledDose> todayDoses = [];
  List<DoseHistory> allHistory = [];

  Future<void> load() async {
    loading = true;
    notifyListeners();
    onboardingDone = await settings.isOnboardingDone();
    themeMode = await settings.themeMode();
    notificationsEnabled = await settings.notificationsEnabled();
    soundEnabled = await settings.soundEnabled();
    vibrationEnabled = await settings.vibrationEnabled();
    fullScreenEnabled = await settings.fullScreenEnabled();
    snoozeMinutes = await settings.snoozeMinutes();
    profile = await settings.profile();
    geminiApiKey = await settings.geminiApiKey();
    await refreshData();
    loading = false;
    notifyListeners();
  }

  Future<void> refreshData() async {
    if (_refreshing) return;
    _refreshing = true;
    try {
      medicines = await db.getAllMedicines();
      allHistory = await db.getAllHistory();
      todayDoses = await _buildDosesForDate(DateTime.now(), meds: medicines);
      notifyListeners();
    } finally {
      _refreshing = false;
    }
  }

  bool _refreshing = false;
  final Set<String> _missedPersisted = {};

  Future<List<ScheduledDose>> dosesForDate(DateTime date) => _buildDosesForDate(date);

  Future<List<ScheduledDose>> _buildDosesForDate(DateTime date, {List<Medicine>? meds}) async {
    final key = DT.todayKey(date);
    final allMeds = meds ?? await db.getAllMedicines();
    final history = await db.getHistoryForDate(key);
    final historyByDose = <String, DoseHistory>{
      for (final h in history) '${h.medicineId}:${h.scheduledMinutes}': h,
    };
    final now = DateTime.now();
    final isToday = DT.sameDay(date, now);
    final isPastDay = DT.dateOnly(date).isBefore(DT.dateOnly(now));
    final list = <ScheduledDose>[];
    final missedToPersist = <DoseHistory>[];
    for (final med in allMeds) {
      if (!med.isActive) continue;
      final start = DT.parseKey(med.startDate);
      final end = med.endDate != null ? DT.parseKey(med.endDate!) : null;
      final dOnly = DT.dateOnly(date);
      if (dOnly.isBefore(DT.dateOnly(start))) continue;
      if (end != null && dOnly.isAfter(DT.dateOnly(end))) continue;
      for (final t in med.reminderTimes) {
        final h = historyByDose['${med.id}:${t.minutesOfDay}'];
        var status = h?.status ?? DoseStatus.upcoming;
        // Auto-mark missed if past time and still upcoming
        if (status == DoseStatus.upcoming) {
          final scheduledDt = DateTime(date.year, date.month, date.day, t.hour, t.minute);
          if (isPastDay || (isToday && scheduledDt.isBefore(now))) {
            status = DoseStatus.missed;
            // Persist missed doses once per session so history/insights stay consistent.
            final missKey = '${med.id}:$key:${t.minutesOfDay}';
            if (h == null && !_missedPersisted.contains(missKey)) {
              _missedPersisted.add(missKey);
              missedToPersist.add(DoseHistory(
                medicineId: med.id!,
                medicineName: med.name,
                medicineDosage: med.dosage,
                medicineType: med.type.name,
                scheduledDate: key,
                scheduledMinutes: t.minutesOfDay,
                status: DoseStatus.missed,
              ));
            }
          }
        }
        list.add(ScheduledDose(
          medicineId: med.id!,
          medicineName: med.name,
          dosage: med.dosage,
          type: med.type,
          scheduledDate: key,
          scheduledMinutes: t.minutesOfDay,
          status: status,
          actualTakenTime: h?.actualTakenTime,
          historyId: h?.id,
        ));
      }
    }
    if (missedToPersist.isNotEmpty) {
      await db.insertHistoryBatch(missedToPersist);
    }
    list.sort((a,b) {
      final c = a.scheduledMinutes.compareTo(b.scheduledMinutes);
      return c != 0 ? c : a.medicineName.toLowerCase().compareTo(b.medicineName.toLowerCase());
    });
    return list;
  }

  int get takenCount => todayDoses.where((d) => d.status == DoseStatus.taken).length;
  int get totalCount => todayDoses.length;
  double get progress => totalCount == 0 ? 0 : takenCount / totalCount;

  ScheduledDose? get nextDose {
    final nowMin = DateTime.now().hour * 60 + DateTime.now().minute;
    final upcoming = todayDoses.where((d) => d.status == DoseStatus.upcoming && d.scheduledMinutes >= nowMin).toList();
    if (upcoming.isNotEmpty) return upcoming.first;
    final anyUpcoming = todayDoses.where((d) => d.status == DoseStatus.upcoming).toList();
    return anyUpcoming.isNotEmpty ? anyUpcoming.first : null;
  }

  Future<void> addMedicine(Medicine med, List<ReminderTime> times) async {
    final id = await db.insertMedicine(med, times);
    final saved = med.copyWith(id: id, reminderTimes: times.map((t)=>t.copyWith(medicineId: id)).toList());
    await notifications.rescheduleForMedicine(saved);
    await refreshData();
  }

  Future<void> updateMedicine(Medicine med, List<ReminderTime> times) async {
    await db.updateMedicine(med, times);
    final saved = med.copyWith(reminderTimes: times.map((t)=>t.copyWith(medicineId: med.id)).toList());
    await notifications.rescheduleForMedicine(saved);
    await refreshData();
  }

  Future<void> deleteMedicine(Medicine med) async {
    await notifications.cancelForMedicine(med);
    await db.deleteMedicine(med.id!);
    await refreshData();
  }

  Future<void> toggleMedicineActive(Medicine med, bool active) async {
    await db.setMedicineActive(med.id!, active);
    final updated = med.copyWith(isActive: active);
    if (active) {
      await notifications.rescheduleForMedicine(updated);
    } else {
      await notifications.cancelForMedicine(updated);
    }
    await refreshData();
  }

  Future<void> markDose(ScheduledDose dose, DoseStatus status) async {
    final med = medicines.where((m) => m.id == dose.medicineId).firstOrNull;
    await db.upsertDoseStatus(
      medicineId: dose.medicineId,
      medicineName: dose.medicineName,
      medicineDosage: dose.dosage,
      medicineType: dose.type.name,
      scheduledDate: dose.scheduledDate,
      scheduledMinutes: dose.scheduledMinutes,
      status: status.name,
      actualTakenTime: status == DoseStatus.taken ? DateTime.now().toIso8601String() : null,
    );
    // cancel snooze for this dose when acted
    await notifications.cancelDose(dose.medicineId, dose.scheduledDate, dose.scheduledMinutes);
    // If taken/skipped, also cancel the scheduled notification instance for that day (best effort)
    // (one-off already fired or will be harmless)
    await refreshData();
    if (med != null && status == DoseStatus.upcoming) {
      await notifications.rescheduleForMedicine(med);
    }
  }

  Future<void> snoozeDose(ScheduledDose dose) async {
    final med = medicines.where((m) => m.id == dose.medicineId).firstOrNull;
    if (med == null) return;
    await notifications.cancelDose(dose.medicineId, dose.scheduledDate, dose.scheduledMinutes);
    await notifications.scheduleSnooze(med: med, dateKey: dose.scheduledDate, minutes: dose.scheduledMinutes);
  }

  // Settings
  Future<void> setOnboardingDone() async { await settings.setOnboardingDone(true); onboardingDone = true; notifyListeners(); }
  Future<void> setThemeMode(String v) async { await settings.setThemeMode(v); themeMode = v; notifyListeners(); }
  Future<void> setNotificationsEnabled(bool v) async {
    await settings.setNotificationsEnabled(v); notificationsEnabled = v;
    if (v) { await _rescheduleAll(); } else { await notifications.cancelAll(); }
    notifyListeners();
  }
  Future<void> setSoundEnabled(bool v) async { await settings.setSoundEnabled(v); soundEnabled = v; await _rescheduleAll(); notifyListeners(); }
  Future<void> setVibrationEnabled(bool v) async { await settings.setVibrationEnabled(v); vibrationEnabled = v; await _rescheduleAll(); notifyListeners(); }
  Future<void> setFullScreenEnabled(bool v) async { await settings.setFullScreenEnabled(v); fullScreenEnabled = v; await _rescheduleAll(); notifyListeners(); }
  Future<void> setSnoozeMinutes(int v) async { await settings.setSnoozeMinutes(v); snoozeMinutes = v; notifyListeners(); }
  Future<void> saveProfile(UserProfile p) async { await settings.saveProfile(p); profile = p; notifyListeners(); }
  Future<void> setGeminiApiKey(String v) async { await settings.setGeminiApiKey(v); geminiApiKey = v; notifyListeners(); }

  Future<void> _rescheduleAll() async {
    final meds = await db.getAllMedicines();
    for (final m in meds) {
      await notifications.rescheduleForMedicine(m);
    }
  }

  Future<void> rescheduleAllActive() async => _rescheduleAll();
}
