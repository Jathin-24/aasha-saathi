import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/theme.dart';
import '../../models/models.dart';
import '../../services/demo_seed.dart';
import '../../services/notification_service.dart';
import '../settings/settings_sheet.dart';

final guardianModeProvider = StateProvider<bool>((ref) => false);

class GuardianScreen extends ConsumerStatefulWidget {
  const GuardianScreen({super.key});
  @override
  ConsumerState<GuardianScreen> createState() => _GuardianScreenState();
}

class _GuardianScreenState extends ConsumerState<GuardianScreen> {
  int _f = 0; // 0 today, 1 seven days, 2 all

  Future<String?> _ask(String title, String hint) async {
    final c = TextEditingController();
    return showDialog<String>(context: context, builder: (_) => AlertDialog(title: Text(title), content: TextField(controller: c, decoration: InputDecoration(hintText: hint)),
        actions: [TextButton(onPressed: () => Navigator.pop(context), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, c.text.trim()), child: const Text('Save'))]));
  }

  Future<void> _addMedicine() async {
    final s = ref.read(servicesProvider);
    final name = await _ask('Medicine name', 'e.g. BP tablet'); if (name == null || name.isEmpty) return;
    final time = await _ask('Time (HH:MM, 24h)', '08:00'); if (time == null || !RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').hasMatch(time)) return;
    final kind = name.toLowerCase().contains('bp') ? 'bp' : (name.toLowerCase().contains('sugar') ? 'diabetes' : 'other');
    await s.saveMedicine(Medicine(name: name, kind: kind, times: [time.padLeft(5, '0')]));
    await DemoSeed.ensureToday(s);
    await NotificationService.instance.scheduleMedicines(s.medicines(), language: s.profile().language, mealReminders: s.profile().mealReminders, dailySummary: s.profile().dailySummary);
    ref.read(assistantProvider).refresh();
  }


  Future<void> _editMedicine(Medicine medicine) async {
    final name = TextEditingController(text: medicine.name);
    final times = TextEditingController(text: medicine.times.join(', '));
    final result = await showDialog<bool>(context: context, builder: (_) => AlertDialog(
      title: const Text('Edit medicine schedule'),
      content: Column(mainAxisSize: MainAxisSize.min, children: [
        TextField(controller: name, decoration: const InputDecoration(labelText: 'Medicine name')),
        TextField(controller: times, decoration: const InputDecoration(labelText: 'Times (HH:MM, comma separated)')),
      ]),
      actions: [TextButton(onPressed: () => Navigator.pop(context, false), child: const Text('Cancel')), FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Save'))],
    ));
    if (result == true && name.text.trim().isNotEmpty) {
      final parsed = times.text.split(',').map((v) => v.trim()).where((v) => RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').hasMatch(v)).map((v) => v.padLeft(5, '0')).toList();
      if (parsed.isNotEmpty) {
        final s = ref.read(servicesProvider);
        await s.saveMedicine(Medicine(id: medicine.id, name: name.text.trim(), kind: medicine.kind, times: parsed, active: medicine.active));
        await DemoSeed.ensureToday(s);
        await NotificationService.instance.scheduleMedicines(s.medicines(), language: s.profile().language, mealReminders: s.profile().mealReminders, dailySummary: s.profile().dailySummary);
        ref.read(assistantProvider).refresh();
      }
    }
    name.dispose(); times.dispose();
  }

  Future<void> _addContact() async {
    final s = ref.read(servicesProvider);
    final name = await _ask('Contact name', 'e.g. Ravi (son)'); if (name == null || name.isEmpty) return;
    final phone = await _ask('Phone', '+91…'); if (phone == null || phone.isEmpty) return;
    await s.saveGuardian(Guardian(name: name, phone: phone, isEmergency: s.guardians().isEmpty));
    ref.read(assistantProvider).refresh();
  }

  @override
  Widget build(BuildContext context) {
    ref.watch(assistantProvider);
    final s = ref.read(servicesProvider); final t = Theme.of(context).textTheme; final gm = ref.watch(guardianModeProvider);
    final now = s.now();
    final cut = switch (_f) { 0 => DateTime(now.year, now.month, now.day), 1 => now.subtract(const Duration(days: 7)), _ => DateTime(2000) };
    final events = s.activity().where((e) => e.at.isAfter(cut)).toList();
    final p = s.profile();
    final doses = s.medEvents().where((e) => e.scheduledAt.year == now.year && e.scheduledAt.month == now.month && e.scheduledAt.day == now.day).map(s.derive).toList();
    int c(DoseStatus d) => doses.where((x) => x == d).length;
    Widget stat(String l, int n, Color col) => Expanded(child: Card(child: Padding(padding: const EdgeInsets.all(12), child: Column(children: [Text('$n', style: t.headlineMedium?.copyWith(color: col)), Text(l, style: t.bodyMedium)]))));
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Guardian Dashboard', style: t.headlineMedium),
      SwitchListTile(title: const Text('Guardian mode (editing)'), subtitle: const Text('Prototype: no login. Production needs authentication.'), value: gm, onChanged: (v) => ref.read(guardianModeProvider.notifier).state = v),
      Card(child: ListTile(leading: const Icon(Icons.elderly), title: Text(p.name, style: t.titleLarge), subtitle: Text('Language: ${p.language.toUpperCase()}'))),
      Row(children: [stat('Taken', c(DoseStatus.taken), AppColors.forest), stat('Pending', c(DoseStatus.pending), AppColors.gold), stat('Unconfirmed', c(DoseStatus.unconfirmed), Colors.orange.shade800), stat('Missed', c(DoseStatus.missed), AppColors.emergency)]),
      Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(s.dailySummary(), style: t.bodyLarge))),
      if (gm) Wrap(spacing: 8, children: [
        FilledButton.tonalIcon(onPressed: _addMedicine, icon: const Icon(Icons.add), label: const Text('Add medicine')),
        FilledButton.tonalIcon(onPressed: _addContact, icon: const Icon(Icons.person_add), label: const Text('Add contact')),
        FilledButton.tonalIcon(onPressed: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const SettingsSheet()), icon: const Icon(Icons.settings), label: const Text('Settings')),
      ]),
      if (gm) for (final m in s.medicines()) SwitchListTile(title: Text('${m.name}  ${m.times.join(', ')}'), secondary: IconButton(tooltip: 'Edit schedule', onPressed: () => _editMedicine(m), icon: const Icon(Icons.edit)), value: m.active, onChanged: (v) async { await s.saveMedicine(Medicine(id: m.id, name: m.name, kind: m.kind, times: m.times, active: v)); await NotificationService.instance.scheduleMedicines(s.medicines(), language: s.profile().language, mealReminders: s.profile().mealReminders, dailySummary: s.profile().dailySummary); ref.read(assistantProvider).refresh(); }),
      const SizedBox(height: 8),
      SegmentedButton<int>(segments: const [ButtonSegment(value: 0, label: Text('Today')), ButtonSegment(value: 1, label: Text('7 days')), ButtonSegment(value: 2, label: Text('All'))], selected: {_f}, onSelectionChanged: (v) => setState(() => _f = v.first)),
      for (final e in events) ListTile(dense: true, leading: Icon(_icon(e.type)), title: Text(e.title), subtitle: Text('${e.at.day}/${e.at.month} ${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}${e.simulated ? '  • simulated' : ''}')),
      if (events.isEmpty) Text('No activity in this period.', style: t.bodyMedium),
    ]);
  }

  IconData _icon(String t) => switch (t) { 'medicine' => Icons.medication, 'mood' => Icons.mood, 'scam' => Icons.shield, 'emergency' => Icons.emergency, _ => Icons.chat };
}
