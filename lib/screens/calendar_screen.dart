import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/dose_history.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ui.dart';

class CalendarScreen extends StatefulWidget {
  const CalendarScreen({super.key});
  @override
  State<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends State<CalendarScreen> {
  DateTime _month = DateTime(DateTime.now().year, DateTime.now().month);
  DateTime _selected = DT.dateOnly(DateTime.now());
  List<ScheduledDose> _doses = [];
  bool _loading = true;

  @override
  void initState() { super.initState(); _load(); }

  Future<void> _load() async {
    setState(() => _loading = true);
    final doses = await context.read<AppProvider>().dosesForDate(_selected);
    if (!mounted) return;
    setState(() { _doses = doses; _loading = false; });
  }

  @override
  Widget build(BuildContext context) {
    final days = DT.daysInMonth(_month);
    final firstWeekday = DateTime(_month.year, _month.month, 1).weekday % 7; // Sun=0
    final cells = <DateTime?>[...List.filled(firstWeekday, null), ...days];
    while (cells.length % 7 != 0) cells.add(null);

    return Scaffold(
      appBar: AppBar(title: const Text('Calendar')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        Row(children: [
          IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month - 1)), icon: const Icon(Icons.chevron_left)),
          Expanded(child: Center(child: Text(DT.fmtMonth(_month), style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 18)))),
          IconButton(onPressed: () => setState(() => _month = DateTime(_month.year, _month.month + 1)), icon: const Icon(Icons.chevron_right)),
        ]),
        const SizedBox(height: 8),
        Row(children: ['Sun','Mon','Tue','Wed','Thu','Fri','Sat'].map((d) => Expanded(child: Center(child: Text(d, style: TextStyle(color: Colors.grey.shade700, fontWeight: FontWeight.w600))))).toList()),
        const SizedBox(height: 8),
        GridView.builder(
          shrinkWrap: true, physics: const NeverScrollableScrollPhysics(),
          gridDelegate: const SliverGridDelegateWithFixedCrossAxisCount(crossAxisCount: 7, mainAxisSpacing: 6, crossAxisSpacing: 6),
          itemCount: cells.length,
          itemBuilder: (_, i) {
            final d = cells[i];
            if (d == null) return const SizedBox.shrink();
            final selected = DT.sameDay(d, _selected);
            final today = DT.sameDay(d, DateTime.now());
            return InkWell(borderRadius: BorderRadius.circular(12), onTap: () { setState(() => _selected = d); _load(); },
              child: Container(decoration: BoxDecoration(color: selected ? AppColors.primary : (today ? AppColors.primary.withOpacity(.1) : null), borderRadius: BorderRadius.circular(12)),
                child: Center(child: Text('${d.day}', style: TextStyle(fontWeight: FontWeight.w700, color: selected ? Colors.white : null)))));
          },
        ),
        const SizedBox(height: 16),
        SectionTitle('Doses on ${DT.fmtLong(_selected)}'),
        const SizedBox(height: 8),
        if (_loading) const Center(child: Padding(padding: EdgeInsets.all(16), child: CircularProgressIndicator()))
        else if (_doses.isEmpty) const InfoCard(child: Text('No scheduled medicines for this day.'))
        else ..._doses.map((d) => Card(margin: const EdgeInsets.only(bottom: 8), child: ListTile(
          leading: CircleAvatar(backgroundColor: AppColors.primary.withOpacity(.1), child: Text(d.type.icon)),
          title: Text(d.medicineName, style: const TextStyle(fontWeight: FontWeight.w700)),
          subtitle: Text('${d.dosage.isEmpty ? d.type.label : d.dosage} • ${DT.fmtMinutes(d.scheduledMinutes)}'),
          trailing: StatusChip(d.status),
        ))),
      ]),
    );
  }
}
