import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dose_history.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ui.dart';

class HistoryScreen extends StatefulWidget {
  const HistoryScreen({super.key});
  @override
  State<HistoryScreen> createState() => _HistoryScreenState();
}

class _HistoryScreenState extends State<HistoryScreen> {
  String filter = 'All';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    var items = app.allHistory;
    if (filter != 'All') {
      items = items.where((h) => h.status.label == filter).toList();
    }
    final grouped = <String, List<DoseHistory>>{};
    for (final h in items) {
      grouped.putIfAbsent(h.scheduledDate, () => []).add(h);
    }
    final dates = grouped.keys.toList()..sort((a,b)=> b.compareTo(a));

    final taken = items.where((e)=>e.status==DoseStatus.taken).length;
    final missed = items.where((e)=>e.status==DoseStatus.missed).length;
    final skipped = items.where((e)=>e.status==DoseStatus.skipped).length;

    return Scaffold(
      appBar: AppBar(title: const Text('History')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Wrap(spacing: 8, runSpacing: 8, children: ['All','Taken','Missed','Skipped'].map((f) => ChoiceChip(label: Text(f), selected: filter==f, onSelected: (_) => setState(()=>filter=f))).toList()),
        const SizedBox(height: 12),
        Row(children: [
          _SummaryBox(label: 'Taken', value: '$taken', color: AppColors.taken),
          const SizedBox(width: 8),
          _SummaryBox(label: 'Missed', value: '$missed', color: AppColors.missed),
          const SizedBox(width: 8),
          _SummaryBox(label: 'Skipped', value: '$skipped', color: AppColors.skipped),
        ]),
        const SizedBox(height: 16),
        if (dates.isEmpty)
          const EmptyState(icon: Icons.history_rounded, title: 'No history yet', message: 'Your medicine actions will appear here.')
        else
          ...dates.map((date) {
            final list = grouped[date]!..sort((a,b)=>a.scheduledMinutes.compareTo(b.scheduledMinutes));
            return Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Padding(padding: const EdgeInsets.symmetric(vertical: 8), child: Text(DT.fmtLong(DT.parseKey(date)), style: const TextStyle(fontWeight: FontWeight.w800))),
              ...list.map((h) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
                leading: CircleAvatar(backgroundColor: _color(h.status).withOpacity(.12), child: Icon(_icon(h.status), color: _color(h.status))),
                title: Text(h.medicineName, style: const TextStyle(fontWeight: FontWeight.w700)),
                subtitle: Text('${h.medicineDosage.isEmpty ? h.medicineType : h.medicineDosage} • ${DT.fmtMinutes(h.scheduledMinutes)}'),
                trailing: StatusChip(h.status),
              ))),
            ]);
          }),
      ]),
    );
  }

  Color _color(DoseStatus s) => switch (s) { DoseStatus.taken => AppColors.taken, DoseStatus.missed => AppColors.missed, DoseStatus.skipped => AppColors.skipped, DoseStatus.upcoming => AppColors.upcoming };
  IconData _icon(DoseStatus s) => switch (s) { DoseStatus.taken => Icons.check_circle, DoseStatus.missed => Icons.error, DoseStatus.skipped => Icons.remove_circle, DoseStatus.upcoming => Icons.schedule };
}

class _SummaryBox extends StatelessWidget {
  final String label; final String value; final Color color;
  const _SummaryBox({required this.label, required this.value, required this.color});
  @override
  Widget build(BuildContext context) {
    return Expanded(child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
      child: Column(children: [Text(value, style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)), const SizedBox(height: 2), Text(label)])));
  }
}
