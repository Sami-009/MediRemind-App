import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import '../models/enums.dart';
import '../providers/app_provider.dart';
import '../theme/app_theme.dart';
import '../widgets/ui.dart';

class InsightsScreen extends StatelessWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final app = context.watch<AppProvider>();
    final history = app.allHistory;
    final taken = history.where((h) => h.status == DoseStatus.taken).length;
    final missed = history.where((h) => h.status == DoseStatus.missed).length;
    final skipped = history.where((h) => h.status == DoseStatus.skipped).length;
    final total = taken + missed + skipped;
    final adherence = total == 0 ? 0.0 : taken / total;

    final byMed = <String, List<int>>{}; // [taken,total]
    for (final h in history.where((h) => h.status != DoseStatus.upcoming)) {
      final entry = byMed.putIfAbsent(h.medicineName, () => [0,0]);
      entry[1] += 1;
      if (h.status == DoseStatus.taken) entry[0] += 1;
    }
    final medNames = byMed.keys.toList()..sort();

    String message;
    if (total == 0) message = 'Start tracking your medicines to see insights here.';
    else if (adherence >= 0.9) message = 'Excellent! You are staying very consistent with your medicines.';
    else if (adherence >= 0.7) message = 'Good progress. A little more consistency will make a big difference.';
    else message = 'You can do better. Try setting reminders and taking doses on time.';

    return Scaffold(
      appBar: AppBar(title: const Text('Insights')),
      body: ListView(padding: const EdgeInsets.all(16), children: [
        InfoCard(child: Column(children: [
          SizedBox(width: 120, height: 120, child: Stack(fit: StackFit.expand, children: [
            CircularProgressIndicator(value: adherence, strokeWidth: 12, backgroundColor: Colors.grey.shade200, color: AppColors.primary),
            Center(child: Text('${(adherence * 100).round()}%', style: Theme.of(context).textTheme.headlineSmall?.copyWith(fontWeight: FontWeight.w800))),
          ])),
          const SizedBox(height: 12),
          Text('Adherence', style: Theme.of(context).textTheme.titleMedium?.copyWith(fontWeight: FontWeight.w700)),
          const SizedBox(height: 6),
          Text(message, textAlign: TextAlign.center, style: TextStyle(color: Colors.grey.shade700)),
        ])),
        const SizedBox(height: 16),
        Row(children: [
          _stat('Taken', taken, AppColors.taken),
          const SizedBox(width: 8),
          _stat('Missed', missed, AppColors.missed),
          const SizedBox(width: 8),
          _stat('Skipped', skipped, AppColors.skipped),
        ]),
        const SizedBox(height: 20),
        const SectionTitle('Medicine-wise adherence'),
        const SizedBox(height: 8),
        if (medNames.isEmpty)
          const InfoCard(child: Text('No medicine history available yet.'))
        else
          ...medNames.map((name) {
            final v = byMed[name]!;
            final p = v[1] == 0 ? 0.0 : v[0] / v[1];
            return Card(margin: const EdgeInsets.only(bottom: 10), child: Padding(padding: const EdgeInsets.all(14), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
              Row(children: [Expanded(child: Text(name, style: const TextStyle(fontWeight: FontWeight.w700))), Text('${(p*100).round()}%')]),
              const SizedBox(height: 8),
              LinearProgressIndicator(value: p, minHeight: 8, borderRadius: BorderRadius.circular(99), backgroundColor: Colors.grey.shade200, color: AppColors.primary),
              const SizedBox(height: 6),
              Text('${v[0]} taken out of ${v[1]} recorded doses', style: TextStyle(color: Colors.grey.shade700, fontSize: 12)),
            ])));
          }),
      ]),
    );
  }

  Widget _stat(String label, int value, Color color) => Expanded(child: Container(padding: const EdgeInsets.all(14), decoration: BoxDecoration(color: color.withOpacity(.1), borderRadius: BorderRadius.circular(16)),
    child: Column(children: [Text('$value', style: TextStyle(color: color, fontSize: 22, fontWeight: FontWeight.w800)), Text(label)])));
}
