import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ui.dart';
import 'add_edit_medicine_screen.dart';
import 'medicine_detail_screen.dart';

class MedicinesScreen extends StatefulWidget {
  const MedicinesScreen({super.key});
  @override
  State<MedicinesScreen> createState() => _MedicinesScreenState();
}

class _MedicinesScreenState extends State<MedicinesScreen> {
  String query = '';
  String filter = 'All';
  String sort = 'Name';

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    var meds = app.medicines.where((m) => m.name.toLowerCase().contains(query.toLowerCase())).toList();
    if (filter == 'Active') meds = meds.where((m) => m.isActive).toList();
    if (filter == 'Paused') meds = meds.where((m) => !m.isActive).toList();
    if (sort == 'Time') {
      meds.sort((a,b) => (a.reminderTimes.firstOrNull?.minutesOfDay ?? 9999).compareTo(b.reminderTimes.firstOrNull?.minutesOfDay ?? 9999));
    } else {
      meds.sort((a,b) => a.name.toLowerCase().compareTo(b.name.toLowerCase()));
    }

    return Scaffold(
      appBar: AppBar(title: const Text('Medicines'), actions: [
        IconButton(icon: const Icon(Icons.add), onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditMedicineScreen()))),
      ]),
      body: Column(children: [
        Padding(padding: const EdgeInsets.fromLTRB(16, 8, 16, 8), child: TextField(
          decoration: const InputDecoration(prefixIcon: Icon(Icons.search), hintText: 'Search medicine...'),
          onChanged: (v) => setState(() => query = v),
        )),
        Padding(padding: const EdgeInsets.symmetric(horizontal: 16), child: Row(children: [
          Expanded(child: DropdownButtonFormField<String>(value: filter, items: const [
            DropdownMenuItem(value: 'All', child: Text('All')),
            DropdownMenuItem(value: 'Active', child: Text('Active')),
            DropdownMenuItem(value: 'Paused', child: Text('Paused')),
          ], onChanged: (v) => setState(() => filter = v ?? 'All'), decoration: const InputDecoration(labelText: 'Filter'))),
          const SizedBox(width: 10),
          Expanded(child: DropdownButtonFormField<String>(value: sort, items: const [
            DropdownMenuItem(value: 'Name', child: Text('Sort by name')),
            DropdownMenuItem(value: 'Time', child: Text('Sort by time')),
          ], onChanged: (v) => setState(() => sort = v ?? 'Name'), decoration: const InputDecoration(labelText: 'Sort'))),
        ])),
        const SizedBox(height: 8),
        Expanded(child: meds.isEmpty
          ? EmptyState(icon: Icons.medication_outlined, title: 'No medicines found', message: query.isEmpty ? 'Add your first medicine to start reminders.' : 'Try a different search or filter.', actionLabel: query.isEmpty ? 'Add medicine' : null, onAction: query.isEmpty ? () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditMedicineScreen())) : null)
          : ListView.builder(padding: const EdgeInsets.fromLTRB(16, 0, 16, 20), itemCount: meds.length, itemBuilder: (_, i) => _MedicineCard(med: meds[i]))),
      ]),
    );
  }
}

class _MedicineCard extends StatelessWidget {
  final Medicine med;
  const _MedicineCard({required this.med});
  @override
  Widget build(BuildContext context) {
    final times = med.reminderTimes.map((t) => DT.fmtTime(t.hour, t.minute)).join(', ');
    return Card(margin: const EdgeInsets.only(bottom: 10), child: InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => MedicineDetailScreen(medicineId: med.id!))),
      child: Padding(padding: const EdgeInsets.all(14), child: Row(children: [
        CircleAvatar(radius: 24, backgroundColor: AppColors.primary.withOpacity(.12), child: Text(med.type.icon, style: const TextStyle(fontSize: 22))),
        const SizedBox(width: 12),
        Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
          Text(med.name, style: const TextStyle(fontWeight: FontWeight.w800, fontSize: 16)),
          const SizedBox(height: 2),
          Text('${med.type.label}${med.dosage.isNotEmpty ? ' • ${med.dosage}' : ''}', style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 4),
          Text(times.isEmpty ? 'No reminder time' : times, style: const TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
        ])),
        const SizedBox(width: 8),
        Column(children: [
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: (med.isActive ? AppColors.taken : AppColors.skipped).withOpacity(.12), borderRadius: BorderRadius.circular(999)),
            child: Text(med.isActive ? 'Active' : 'Paused', style: TextStyle(color: med.isActive ? AppColors.taken : AppColors.skipped, fontWeight: FontWeight.w700, fontSize: 12))),
          const SizedBox(height: 4),
          const Icon(Icons.chevron_right_rounded, color: Colors.grey),
        ]),
      ])),
    ));
  }
}
