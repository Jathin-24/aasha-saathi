import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/theme.dart';
import '../../models/models.dart';

class MedicineScreen extends ConsumerWidget {
  const MedicineScreen({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(assistantProvider);
    final s = ref.read(servicesProvider); final t = Theme.of(context).textTheme;
    final d = s.now();
    final meds = {for (final m in s.medicines()) m.id: m};
    final today = s.medEvents().where((e) => e.scheduledAt.year == d.year && e.scheduledAt.month == d.month && e.scheduledAt.day == d.day && meds[e.medicineId]?.active == true).toList()
      ..sort((a, b) => a.scheduledAt.compareTo(b.scheduledAt));
    final taken = today.where((e) => s.derive(e) == DoseStatus.taken).length;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Medicine', style: t.headlineMedium),
      Text('Today: $taken of ${today.length} confirmed', style: t.bodyLarge),
      const SizedBox(height: 12),
      for (final e in today) _tile(context, ref, e, meds[e.medicineId]!, s.derive(e)),
      if (today.isEmpty) Text('No medicines scheduled today.', style: t.bodyLarge),
      const SizedBox(height: 8),
      Text('Reminders only. This app never gives dosage advice.', style: t.bodyMedium?.copyWith(fontSize: 14)),
    ]);
  }

  Widget _tile(BuildContext c, WidgetRef ref, MedicineEvent e, Medicine m, DoseStatus st) {
    final t = Theme.of(c).textTheme;
    final (label, color) = switch (st) {
      DoseStatus.taken => ('Taken ✓', AppColors.forest),
      DoseStatus.pending => ('Pending', AppColors.gold),
      DoseStatus.unconfirmed => ('Not confirmed', Colors.orange.shade800),
      DoseStatus.missed => ('Missed', AppColors.emergency),
    };
    final hh = e.scheduledAt.hour.toString().padLeft(2, '0'), mm = e.scheduledAt.minute.toString().padLeft(2, '0');
    return Card(child: Padding(padding: const EdgeInsets.all(16), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
      Text(m.name, style: t.titleLarge), Text('$hh:$mm', style: t.bodyLarge),
      const SizedBox(height: 8),
      Row(children: [
        Chip(label: Text(label, style: TextStyle(fontSize: 20, color: color, fontWeight: FontWeight.w600))),
        const Spacer(),
        if (st != DoseStatus.taken) FilledButton(onPressed: () async {
          await ref.read(servicesProvider).dispatch('confirm_medicine_taken', {'medicine': m.name});
          ref.read(assistantProvider).refresh();
        }, child: const Text('I took it')),
      ]),
    ])));
  }
}
