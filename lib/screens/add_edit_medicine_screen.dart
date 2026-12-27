import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/medicine.dart';
import '../providers/app_provider.dart';
import '../utils/date_time_utils.dart';

class AddEditMedicineScreen extends StatefulWidget {
  final Medicine? medicine;
  const AddEditMedicineScreen({super.key, this.medicine});
  @override
  State<AddEditMedicineScreen> createState() => _AddEditMedicineScreenState();
}

class _AddEditMedicineScreenState extends State<AddEditMedicineScreen> {
  final _form = GlobalKey<FormState>();
  late final TextEditingController _name;
  late final TextEditingController _dosage;
  late final TextEditingController _notes;
  MedicineType _type = MedicineType.tablet;
  String _instructions = 'After food';
  String _frequency = 'Daily';
  DateTime _start = DT.dateOnly(DateTime.now());
  DateTime? _end;
  bool _active = true;
  List<TimeOfDay> _times = [const TimeOfDay(hour: 8, minute: 0)];
  bool _saving = false;

  bool get isEdit => widget.medicine != null;

  @override
  void initState() {
    super.initState();
    final m = widget.medicine;
    _name = TextEditingController(text: m?.name ?? '');
    _dosage = TextEditingController(text: m?.dosage ?? '');
    _notes = TextEditingController(text: m?.notes ?? '');
    if (m != null) {
      _type = m.type;
      _instructions = m.instructions.isEmpty ? 'After food' : m.instructions;
      _frequency = m.frequency.isEmpty ? 'Daily' : m.frequency;
      _start = DT.parseKey(m.startDate);
      _end = m.endDate != null ? DT.parseKey(m.endDate!) : null;
      _active = m.isActive;
      _times = m.reminderTimes.map((t) => TimeOfDay(hour: t.hour, minute: t.minute)).toList();
      if (_times.isEmpty) _times = [const TimeOfDay(hour: 8, minute: 0)];
    }
  }

  @override
  void dispose() { _name.dispose(); _dosage.dispose(); _notes.dispose(); super.dispose(); }

  Future<void> _pickStart() async {
    final picked = await showDatePicker(context: context, initialDate: _start, firstDate: DateTime(2020), lastDate: DateTime(2100));
    if (picked != null) setState(() { _start = DT.dateOnly(picked); if (_end != null && _end!.isBefore(_start)) _end = null; });
  }
  Future<void> _pickEnd() async {
    final picked = await showDatePicker(context: context, initialDate: _end ?? _start, firstDate: _start, lastDate: DateTime(2100));
    if (picked != null) setState(() => _end = DT.dateOnly(picked));
  }
  Future<void> _addTime() async {
    final picked = await showTimePicker(context: context, initialTime: const TimeOfDay(hour: 8, minute: 0));
    if (picked == null) return;
    final exists = _times.any((t) => t.hour == picked.hour && t.minute == picked.minute);
    if (exists) { _msg('This time is already added.'); return; }
    setState(() { _times.add(picked); _times.sort((a,b)=> (a.hour*60+a.minute).compareTo(b.hour*60+b.minute)); });
  }
  Future<void> _editTime(int i) async {
    final picked = await showTimePicker(context: context, initialTime: _times[i]);
    if (picked == null) return;
    final exists = _times.asMap().entries.any((e) => e.key != i && e.value.hour == picked.hour && e.value.minute == picked.minute);
    if (exists) { _msg('This time is already added.'); return; }
    setState(() { _times[i] = picked; _times.sort((a,b)=> (a.hour*60+a.minute).compareTo(b.hour*60+b.minute)); });
  }

  void _msg(String m) => ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(m), behavior: SnackBarBehavior.floating));

  Future<void> _save() async {
    if (!_form.currentState!.validate()) return;
    if (_times.isEmpty) { _msg('Please add at least one reminder time.'); return; }
    if (_end != null && _end!.isBefore(_start)) { _msg('End date cannot be before start date.'); return; }
    setState(() => _saving = true);
    final app = context.read<AppProvider>();
    final med = Medicine(
      id: widget.medicine?.id,
      name: _name.text.trim(),
      type: _type,
      dosage: _dosage.text.trim(),
      instructions: _instructions,
      startDate: DT.todayKey(_start),
      endDate: _end == null ? null : DT.todayKey(_end),
      frequency: _frequency,
      notes: _notes.text.trim(),
      isActive: _active,
      createdAt: widget.medicine?.createdAt ?? DateTime.now().toIso8601String(),
    );
    final times = _times.map((t) => ReminderTime(medicineId: med.id ?? 0, hour: t.hour, minute: t.minute)).toList();
    try {
      if (isEdit) {
        await app.updateMedicine(med, times);
      } else {
        await app.addMedicine(med, times);
      }
      if (!mounted) return;
      _msg(isEdit ? 'Medicine updated.' : 'Medicine added.');
      Navigator.pop(context);
    } catch (e) {
      if (!mounted) return;
      _msg('Could not save medicine. Please try again.');
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(isEdit ? 'Edit Medicine' : 'Add Medicine')),
      body: Form(
        key: _form,
        child: ListView(padding: const EdgeInsets.all(16), children: [
          TextFormField(controller: _name, decoration: const InputDecoration(labelText: 'Medicine name *'), textCapitalization: TextCapitalization.words,
            validator: (v) => (v == null || v.trim().isEmpty) ? 'Medicine name is required' : null),
          const SizedBox(height: 12),
          DropdownButtonFormField<MedicineType>(value: _type, decoration: const InputDecoration(labelText: 'Medicine type'),
            items: MedicineType.values.map((t) => DropdownMenuItem(value: t, child: Text('${t.icon}  ${t.label}'))).toList(),
            onChanged: (v) => setState(() => _type = v ?? MedicineType.tablet)),
          const SizedBox(height: 12),
          TextFormField(controller: _dosage, decoration: const InputDecoration(labelText: 'Dosage / strength (e.g. 500mg, 1 tablet)')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(value: _instructions, decoration: const InputDecoration(labelText: 'Instructions'),
            items: const ['Before food','After food','With water','Before sleep','As directed']
              .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _instructions = v ?? 'After food')),
          const SizedBox(height: 12),
          DropdownButtonFormField<String>(value: _frequency, decoration: const InputDecoration(labelText: 'Frequency'),
            items: const ['Daily','Every 8 hours','Every 12 hours','Specific days','As needed']
              .map((e) => DropdownMenuItem(value: e, child: Text(e))).toList(),
            onChanged: (v) => setState(() => _frequency = v ?? 'Daily')),
          const SizedBox(height: 16),
          Row(children: [
            Expanded(child: OutlinedButton.icon(onPressed: _pickStart, icon: const Icon(Icons.calendar_today), label: Text('Start: ${DT.fmtShort(_start)}'))),
            const SizedBox(width: 10),
            Expanded(child: OutlinedButton.icon(onPressed: _pickEnd, icon: const Icon(Icons.event), label: Text(_end == null ? 'End: None' : 'End: ${DT.fmtShort(_end!)}'))),
          ]),
          if (_end != null) Align(alignment: Alignment.centerLeft, child: TextButton(onPressed: () => setState(() => _end = null), child: const Text('Clear end date'))),
          const SizedBox(height: 8),
          Row(children: [
            Text('Reminder times', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
            const Spacer(),
            TextButton.icon(onPressed: _addTime, icon: const Icon(Icons.add_alarm), label: const Text('Add time')),
          ]),
          if (_times.isEmpty)
            const Padding(padding: EdgeInsets.symmetric(vertical: 8), child: Text('No reminder times added yet.'))
          else
            Wrap(spacing: 8, runSpacing: 8, children: List.generate(_times.length, (i) {
              final t = _times[i];
              return InputChip(
                label: Text(DT.fmtTime(t.hour, t.minute)),
                onPressed: () => _editTime(i),
                onDeleted: _times.length == 1 ? null : () => setState(() => _times.removeAt(i)),
                deleteIcon: const Icon(Icons.close, size: 18),
              );
            })),
          const SizedBox(height: 16),
          TextFormField(controller: _notes, decoration: const InputDecoration(labelText: 'Notes (optional)'), maxLines: 3),
          const SizedBox(height: 8),
          SwitchListTile(contentPadding: EdgeInsets.zero, title: const Text('Medicine active'), subtitle: const Text('Pause to stop reminders without deleting'),
            value: _active, onChanged: (v) => setState(() => _active = v)),
          const SizedBox(height: 18),
          FilledButton.icon(onPressed: _saving ? null : _save, icon: _saving ? const SizedBox(width: 18, height: 18, child: CircularProgressIndicator(strokeWidth: 2)) : const Icon(Icons.save_rounded),
            label: Text(isEdit ? 'Save changes' : 'Save medicine')),
          const SizedBox(height: 12),
        ]),
      ),
    );
  }
}
