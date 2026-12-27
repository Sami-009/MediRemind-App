import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:android_intent_plus/android_intent.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../models/dose_history.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ui.dart';
import 'add_edit_medicine_screen.dart';

class MedicineDetailScreen extends StatefulWidget {
  final int medicineId;
  const MedicineDetailScreen({super.key, required this.medicineId});
  @override
  State<MedicineDetailScreen> createState() => _MedicineDetailScreenState();
}

class _MedicineDetailScreenState extends State<MedicineDetailScreen> {
  List<DoseHistory> _history = [];
  bool _loadingHistory = true;

  @override
  void initState() {
    super.initState();
    _loadHistory();
  }

  Future<void> _loadHistory() async {
    final h = await context.read<AppProvider>().db.getHistoryForMedicine(widget.medicineId);
    if (!mounted) return;
    setState(() { _history = h; _loadingHistory = false; });
  }

  Future<void> _setPhoneClock(Medicine med) async {
    if (med.reminderTimes.isEmpty) return;
    final t = med.reminderTimes.first;
    try {
      final intent = AndroidIntent(action: 'android.intent.action.SET_ALARM', arguments: <String, dynamic>{
        'android.intent.extra.alarm.HOUR': t.hour,
        'android.intent.extra.alarm.MINUTES': t.minute,
        'android.intent.extra.alarm.MESSAGE': 'MediRemind: ${med.name}',
        'android.intent.extra.alarm.SKIP_UI': false,
      });
      await intent.launch();
    } catch (e) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Could not open phone clock app.'), behavior: SnackBarBehavior.floating));
    }
  }

  Future<void> _confirmDelete(Medicine med) async {
    final ok = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Delete medicine?'),
      content: Text('Delete "${med.name}" and its reminders? History records will remain.'),
      actions: [
        TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')),
        FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.missed), onPressed: () => Navigator.pop(context, true), child: const Text('Delete')),
      ],
    ));
    if (ok != true || !mounted) return;
    await context.read<AppProvider>().deleteMedicine(med);
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(const SnackBar(content: Text('Medicine deleted.'), behavior: SnackBarBehavior.floating));
    Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final med = app.medicines.where((m) => m.id == widget.medicineId).firstOrNull;
    if (med == null) {
      return Scaffold(appBar: AppBar(), body: const Center(child: Text('Medicine not found.')));
    }
    return Scaffold(
      appBar: AppBar(title: const Text('Medicine details'), actions: [
        IconButton(icon: const Icon(Icons.edit_outlined), onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => AddEditMedicineScreen(medicine: med)));
          _loadHistory();
        }),
        IconButton(icon: const Icon(Icons.delete_outline), onPressed: () => _confirmDelete(med)),
      ]),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        InfoCard(child: Row(children: [
          CircleAvatar(radius: 28, backgroundColor: AppColors.primary.withOpacity(.12), child: Text(med.type.icon, style: const TextStyle(fontSize: 26))),
          const SizedBox(width: 14),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(med.name, style: Theme.of(context).textTheme.titleLarge?.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 4),
            Text('${med.type.label}${med.dosage.isNotEmpty ? ' • ${med.dosage}' : ''}'),
            const SizedBox(height: 6),
            StatusLike(label: med.isActive ? 'Active' : 'Paused', color: med.isActive ? AppColors.taken : AppColors.skipped),
          ])),
        ])),
        const SizedBox(height: 12),
        InfoCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          _row('Instructions', med.instructions.isEmpty ? '-' : med.instructions),
          _row('Frequency', med.frequency),
          _row('Start date', DT.fmtLong(DT.parseKey(med.startDate))),
          _row('End date', med.endDate == null ? 'No end date' : DT.fmtLong(DT.parseKey(med.endDate!))),
          _row('Notes', med.notes.isEmpty ? '-' : med.notes),
        ])),
        const SizedBox(height: 12),
        InfoCard(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text('Reminder times', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 8),
          Wrap(spacing: 8, runSpacing: 8, children: med.reminderTimes.map((t) => Chip(label: Text(DT.fmtTime(t.hour, t.minute)))).toList()),
          const SizedBox(height: 8),
          OutlinedButton.icon(onPressed: () => _setPhoneClock(med), icon: const Icon(Icons.alarm_add_rounded), label: const Text('Set in Phone Clock')),
          const SizedBox(height: 4),
          Text('Opens your phone clock app to create a system alarm (optional extra).', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
        ])),
        const SizedBox(height: 12),
        Row(children: [
          Expanded(child: FilledButton.icon(
            onPressed: () async { await context.read<AppProvider>().toggleMedicineActive(med, !med.isActive); },
            icon: Icon(med.isActive ? Icons.pause_circle_outline : Icons.play_circle_outline),
            label: Text(med.isActive ? 'Pause reminders' : 'Resume reminders'),
          )),
        ]),
        const SizedBox(height: 20),
        Text('Recent history', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
        const SizedBox(height: 8),
        if (_loadingHistory) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
        else if (_history.isEmpty) const InfoCard(child: Text('No history yet for this medicine.'))
        else ..._history.take(20).map((h) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
          leading: Icon(_statusIcon(h.status), color: _statusColor(h.status)),
          title: Text('${DT.fmtLong(DT.parseKey(h.scheduledDate))} • ${DT.fmtMinutes(h.scheduledMinutes)}'),
          subtitle: Text(h.actualTakenTime != null ? 'Actual: ${DT.fmtTime(DateTime.parse(h.actualTakenTime!).hour, DateTime.parse(h.actualTakenTime!).minute)}' : h.status.label),
          trailing: StatusChip(h.status),
        ))),
      ]),
    );
  }

  Widget _row(String label, String value) => Padding(
    padding: const EdgeInsets.only(bottom: 8),
    child: Row(crossAxisAlignment: CrossAxisAlignment.start, children: [
      SizedBox(width: 100, child: Text(label, style: TextStyle(color: Colors.grey.shade700))),
      Expanded(child: Text(value, style: const TextStyle(fontWeight: FontWeight.w600))),
    ]),
  );
}

class StatusLike extends StatelessWidget {
  final String label; final Color color;
  const StatusLike({super.key, required this.label, required this.color});
  @override
  Widget build(BuildContext context) => Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: color.withOpacity(.12), borderRadius: BorderRadius.circular(999)), child: Text(label, style: TextStyle(color: color, fontWeight: FontWeight.w700, fontSize: 12)));
}

Color _statusColor(DoseStatus s) => switch (s) { DoseStatus.taken => AppColors.taken, DoseStatus.missed => AppColors.missed, DoseStatus.skipped => AppColors.skipped, DoseStatus.upcoming => AppColors.upcoming };
IconData _statusIcon(DoseStatus s) => switch (s) { DoseStatus.taken => Icons.check_circle, DoseStatus.missed => Icons.error, DoseStatus.skipped => Icons.remove_circle, DoseStatus.upcoming => Icons.schedule };
