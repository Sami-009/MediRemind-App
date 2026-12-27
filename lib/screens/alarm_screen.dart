import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/dose_history.dart';
import '../providers/app_provider.dart';
import '../utils/date_time_utils.dart';

/// Full-screen ringing alarm shown when a reminder fires (full-screen intent / tap).
class AlarmScreen extends StatefulWidget {
  final Map<String, dynamic> payload;
  const AlarmScreen({super.key, required this.payload});

  @override
  State<AlarmScreen> createState() => _AlarmScreenState();
}

class _AlarmScreenState extends State<AlarmScreen> {
  Timer? _vibeTimer;
  bool _acting = false;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => _startAlarm());
  }

  Future<void> _startAlarm() async {
    final app = context.read<AppProvider>();
    if (app.vibrationEnabled) {
      _vibeTimer = Timer.periodic(const Duration(milliseconds: 900), (_) {
        HapticFeedback.vibrate();
      });
      HapticFeedback.vibrate();
    }
  }

  Future<void> _stopAlarm() async {
    _vibeTimer?.cancel();
    _vibeTimer = null;
  }

  @override
  void dispose() {
    _vibeTimer?.cancel();
    super.dispose();
  }

  ScheduledDose? _dose(AppProvider app) {
    final medId = widget.payload['medicineId'];
    final dateKey = widget.payload['date'] as String?;
    final minutes = widget.payload['minutes'];
    if (medId is! int || dateKey == null || minutes is! int) return null;
    final med = app.medicines.where((m) => m.id == medId).firstOrNull;
    if (med == null) return null;
    final existing = app.todayDoses
        .where((d) => d.medicineId == medId && d.scheduledDate == dateKey && d.scheduledMinutes == minutes)
        .firstOrNull;
    if (existing != null) return existing;
    return ScheduledDose(
      medicineId: medId,
      medicineName: med.name,
      dosage: med.dosage,
      type: med.type,
      scheduledDate: dateKey,
      scheduledMinutes: minutes,
      status: DoseStatus.upcoming,
    );
  }

  Future<void> _act(DoseStatus status) async {
    if (_acting) return;
    _acting = true;
    final app = context.read<AppProvider>();
    final dose = _dose(app);
    await _stopAlarm();
    if (dose != null) {
      await app.markDose(dose, status);
    }
    if (mounted) Navigator.of(context).pop();
  }

  Future<void> _snooze() async {
    if (_acting) return;
    _acting = true;
    final app = context.read<AppProvider>();
    final dose = _dose(app);
    await _stopAlarm();
    if (dose != null) {
      await app.snoozeDose(dose);
    }
    if (mounted) Navigator.of(context).pop();
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final dose = _dose(app);
    final theme = Theme.of(context);
    final med = dose == null ? null : app.medicines.where((m) => m.id == dose.medicineId).firstOrNull;

    return PopScope(
      canPop: false,
      child: Scaffold(
        backgroundColor: theme.colorScheme.primary,
        body: SafeArea(
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 24, vertical: 32),
            child: Column(
              children: [
                const Spacer(),
                Container(
                  padding: const EdgeInsets.all(28),
                  decoration: BoxDecoration(
                    color: Colors.white.withValues(alpha: 0.15),
                    shape: BoxShape.circle,
                  ),
                  child: const Icon(Icons.alarm, size: 72, color: Colors.white),
                ),
                const SizedBox(height: 28),
                Text(
                  'Medicine time',
                  style: theme.textTheme.headlineMedium?.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  dose?.medicineName ?? 'Your medicine',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineSmall?.copyWith(color: Colors.white),
                ),
                const SizedBox(height: 8),
                if (dose != null)
                  Text(
                    '${dose.dosage.isEmpty ? dose.type.label : dose.dosage} • ${DT.fmtMinutes(dose.scheduledMinutes)}',
                    style: theme.textTheme.titleMedium?.copyWith(
                      color: Colors.white.withValues(alpha: 0.85),
                    ),
                  ),
                if (med != null) ...[
                  const SizedBox(height: 28),
                  Container(
                    padding: const EdgeInsets.all(20),
                    decoration: BoxDecoration(
                      color: Colors.white,
                      borderRadius: BorderRadius.circular(24),
                    ),
                    child: Text(med.type.icon, style: const TextStyle(fontSize: 48)),
                  ),
                ],
                const Spacer(),
                SizedBox(
                  width: double.infinity,
                  height: 58,
                  child: FilledButton.icon(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: theme.colorScheme.primary,
                    ),
                    onPressed: () => _act(DoseStatus.taken),
                    icon: const Icon(Icons.check_circle),
                    label: const Text('I took it'),
                  ),
                ),
                const SizedBox(height: 12),
                Row(
                  children: [
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                          ),
                          onPressed: _snooze,
                          icon: const Icon(Icons.snooze),
                          label: Text('Snooze ${app.snoozeMinutes}m'),
                        ),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Expanded(
                      child: SizedBox(
                        height: 52,
                        child: OutlinedButton.icon(
                          style: OutlinedButton.styleFrom(
                            foregroundColor: Colors.white,
                            side: BorderSide(color: Colors.white.withValues(alpha: 0.6)),
                          ),
                          onPressed: () => _act(DoseStatus.skipped),
                          icon: const Icon(Icons.close),
                          label: const Text('Skip'),
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
