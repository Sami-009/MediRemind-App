import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../models/dose_history.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../utils/date_time_utils.dart';
import '../widgets/ui.dart';
import 'add_edit_medicine_screen.dart';
import 'ai_assistant_screen.dart';

class HomeScreen extends StatelessWidget {
  const HomeScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final name = app.profile.name.trim().isEmpty ? '' : ', ${app.profile.name.trim().split(' ').first}';
    final next = app.nextDose;
    final doses = app.todayDoses;

    return Scaffold(
      appBar: AppBar(
        title: const Text('MediRemind'),
        actions: [
          IconButton(
            tooltip: 'AI Assistant',
            onPressed: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiAssistantScreen())),
            icon: const Icon(Icons.auto_awesome_rounded),
          ),
        ],
      ),
      floatingActionButton: FloatingActionButton.extended(
        onPressed: () async {
          await Navigator.push(context, MaterialPageRoute(builder: (_) => const AddEditMedicineScreen()));
        },
        icon: const Icon(Icons.add),
        label: const Text('Add medicine'),
      ),
      body: RefreshIndicator(
        onRefresh: () => context.read<AppProvider>().refreshData(),
        child: ListView(padding: const EdgeInsets.fromLTRB(16, 8, 16, 100), children: [
          Text('${DT.greeting()}$name', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800)),
          const SizedBox(height: 4),
          Text(DT.fmtDate(DateTime.now()), style: TextStyle(color: Colors.grey.shade700)),
          const SizedBox(height: 16),

          InfoCard(child: Row(children: [
            SizedBox(width: 72, height: 72, child: Stack(fit: StackFit.expand, children: [
              CircularProgressIndicator(value: app.progress, strokeWidth: 8, backgroundColor: Colors.grey.shade200, color: AppColors.primary),
              Center(child: Text('${(app.progress * 100).round()}%', style: const TextStyle(fontWeight: FontWeight.w800))),
            ])),
            const SizedBox(width: 16),
            Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Text("Today's progress", style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
              const SizedBox(height: 4),
              Text('${app.takenCount} of ${app.totalCount} doses taken', style: TextStyle(color: Colors.grey.shade700)),
              const SizedBox(height: 4),
              Text(app.totalCount == 0 ? 'Add a medicine to get started.' : (app.takenCount == app.totalCount ? 'Great job! All done for today.' : 'Keep going, you\'ve got this.'),
                style: TextStyle(color: AppColors.primary, fontWeight: FontWeight.w600)),
            ])),
          ])),

          const SizedBox(height: 18),
          const SectionTitle('Next medicine'),
          const SizedBox(height: 8),
          if (next == null)
            const InfoCard(child: Text('No upcoming dose. You are all caught up.'))
          else
            _NextDoseCard(dose: next),

          const SizedBox(height: 18),
          InfoCard(child: ListTile(
            leading: const CircleAvatar(backgroundColor: Color(0xFFEAF5F1), child: Icon(Icons.auto_awesome, color: AppColors.primary)),
            title: const Text('AI Assistant', style: TextStyle(fontWeight: FontWeight.w700)),
            subtitle: const Text('Ask about your schedule, missed doses, or adherence tips'),
            trailing: const Icon(Icons.chevron_right),
            onTap: () => Navigator.push(context, MaterialPageRoute(builder: (_) => const AiAssistantScreen())),
          )),

          const SizedBox(height: 18),
          const SectionTitle("Today's timeline"),
          const SizedBox(height: 8),
          if (doses.isEmpty)
            const InfoCard(child: Padding(
              padding: EdgeInsets.symmetric(vertical: 12),
              child: EmptyState(icon: Icons.event_available_rounded, title: 'No doses today', message: 'Your scheduled medicines for today will appear here.'),
            ))
          else
            ...doses.map((d) => _DoseTile(dose: d)),
        ]),
      ),
    );
  }
}

class _NextDoseCard extends StatelessWidget {
  final ScheduledDose dose;
  const _NextDoseCard({required this.dose});
  @override
  Widget build(BuildContext context) {
    final app = context.read<AppProvider>();
    return Card(color: const Color(0xFF2E7D6B), child: Padding(
      padding: const EdgeInsets.all(18),
      child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Row(children: [
          CircleAvatar(backgroundColor: Colors.white24, child: Text(dose.type.icon, style: const TextStyle(fontSize: 20))),
          const SizedBox(width: 12),
          Expanded(child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
            Text(dose.medicineName, style: const TextStyle(color: Colors.white, fontSize: 18, fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text('${dose.dosage.isEmpty ? dose.type.label : dose.dosage} • ${DT.fmtMinutes(dose.scheduledMinutes)}', style: const TextStyle(color: Colors.white70)),
          ])),
          Container(padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 6), decoration: BoxDecoration(color: Colors.white24, borderRadius: BorderRadius.circular(999)),
            child: Text(DT.fmtMinutes(dose.scheduledMinutes), style: const TextStyle(color: Colors.white, fontWeight: FontWeight.w700))),
        ]),
        const SizedBox(height: 14),
        Row(children: [
          Expanded(child: FilledButton.icon(style: FilledButton.styleFrom(backgroundColor: Colors.white, foregroundColor: AppColors.primary),
            onPressed: () async { await app.markDose(dose, DoseStatus.taken); if (context.mounted) _snack(context, 'Marked as taken'); },
            icon: const Icon(Icons.check_circle_outline), label: const Text('Take'))),
          const SizedBox(width: 8),
          Expanded(child: OutlinedButton.icon(style: OutlinedButton.styleFrom(foregroundColor: Colors.white, side: const BorderSide(color: Colors.white54)),
            onPressed: () async { await app.snoozeDose(dose); if (context.mounted) _snack(context, 'Snoozed for ${app.snoozeMinutes} min'); },
            icon: const Icon(Icons.snooze), label: const Text('Snooze'))),
          const SizedBox(width: 8),
          IconButton(onPressed: () async { await app.markDose(dose, DoseStatus.skipped); if (context.mounted) _snack(context, 'Marked as skipped'); },
            icon: const Icon(Icons.close_rounded, color: Colors.white), tooltip: 'Skip'),
        ]),
      ]),
    ));
  }
}

class _DoseTile extends StatelessWidget {
  final ScheduledDose dose;
  const _DoseTile({required this.dose});
  @override
  Widget build(BuildContext context) {
    final app = context.read<AppProvider>();
    return Card(margin: const EdgeInsets.only(bottom: 10), child: ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      leading: CircleAvatar(backgroundColor: AppColors.primary.withOpacity(.1), child: Text(dose.type.icon)),
      title: Text(dose.medicineName, style: const TextStyle(fontWeight: FontWeight.w700)),
      subtitle: Text('${dose.dosage.isEmpty ? dose.type.label : dose.dosage}\n${DT.fmtMinutes(dose.scheduledMinutes)}'),
      isThreeLine: true,
      trailing: dose.isActionable
          ? Wrap(spacing: 4, children: [
              IconButton(icon: const Icon(Icons.check_circle, color: AppColors.taken), tooltip: 'Take', onPressed: () => app.markDose(dose, DoseStatus.taken)),
              IconButton(icon: const Icon(Icons.snooze, color: AppColors.secondary), tooltip: 'Snooze', onPressed: () async { await app.snoozeDose(dose); if (context.mounted) _snack(context, 'Snoozed'); }),
              IconButton(icon: const Icon(Icons.cancel, color: AppColors.skipped), tooltip: 'Skip', onPressed: () => app.markDose(dose, DoseStatus.skipped)),
            ])
          : StatusChip(dose.status),
    ));
  }
}

void _snack(BuildContext context, String msg) {
  ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(msg), behavior: SnackBarBehavior.floating));
}
