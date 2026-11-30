import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../app/shell.dart';
import '../../models/models.dart';
import '../../models/profile.dart';
import '../../services/demo_seed.dart';
import '../../services/notification_service.dart';

class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});
  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  final _name = TextEditingController(text: 'Amma');
  final _guardian = TextEditingController();
  final _phone = TextEditingController();
  final _medicine = TextEditingController();
  final _time = TextEditingController(text: '08:00');
  String _language = 'te';
  bool _saving = false;

  @override
  void dispose() { _name.dispose(); _guardian.dispose(); _phone.dispose(); _medicine.dispose(); _time.dispose(); super.dispose(); }

  Future<void> _finish({bool demo = false}) async {
    setState(() => _saving = true);
    final s = ref.read(servicesProvider);
    if (demo) {
      await DemoSeed.seed(s);
    } else {
      if (_name.text.trim().isEmpty) { setState(() => _saving = false); return; }
      await s.saveProfile(ElderProfile(name: _name.text.trim(), language: _language));
      if (_guardian.text.trim().isNotEmpty && _phone.text.trim().isNotEmpty) {
        await s.saveGuardian(Guardian(name: _guardian.text.trim(), phone: _phone.text.trim(), relation: 'family', isEmergency: true));
      }
      if (_medicine.text.trim().isNotEmpty) {
        final valid = RegExp(r'^([01]?\d|2[0-3]):([0-5]\d)$').hasMatch(_time.text.trim());
        final time = valid ? _time.text.trim().padLeft(5, '0') : '08:00';
        await s.saveMedicine(Medicine(name: _medicine.text.trim(), times: [time]));
        await DemoSeed.ensureToday(s);
      }
      await s.completeOnboarding();
    }
    await NotificationService.instance.scheduleMedicines(s.medicines(), language: s.profile().language, mealReminders: s.profile().mealReminders, dailySummary: s.profile().dailySummary);
    ref.read(assistantProvider).refresh();
    if (mounted) setState(() => _saving = false);
  }

  @override
  Widget build(BuildContext context) => Scaffold(
    body: SafeArea(child: Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 620), child: ListView(padding: const EdgeInsets.all(24), children: [
      const SizedBox(height: 20), const Icon(Icons.volunteer_activism, size: 64),
      const Text('Welcome to Aasha Saathi', textAlign: TextAlign.center, style: TextStyle(fontSize: 30, fontWeight: FontWeight.bold)),
      const SizedBox(height: 8), const Text('Let us set up a few details. A family member can help with this.', textAlign: TextAlign.center, style: TextStyle(fontSize: 18)),
      const SizedBox(height: 24),
      TextField(controller: _name, decoration: const InputDecoration(labelText: 'Elder name', border: OutlineInputBorder())),
      const SizedBox(height: 14),
      DropdownButtonFormField<String>(value: _language, decoration: const InputDecoration(labelText: 'Preferred language', border: OutlineInputBorder()), items: const [DropdownMenuItem(value: 'te', child: Text('తెలుగు')), DropdownMenuItem(value: 'hi', child: Text('हिन्दी')), DropdownMenuItem(value: 'en', child: Text('English'))], onChanged: (v) => setState(() => _language = v ?? 'te')),
      const SizedBox(height: 20), const Text('Family / guardian contact', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8), TextField(controller: _guardian, decoration: const InputDecoration(labelText: 'Contact name', border: OutlineInputBorder())),
      const SizedBox(height: 10), TextField(controller: _phone, keyboardType: TextInputType.phone, decoration: const InputDecoration(labelText: 'Phone number', border: OutlineInputBorder())),
      const SizedBox(height: 20), const Text('Optional first medicine reminder', style: TextStyle(fontSize: 20, fontWeight: FontWeight.w600)),
      const SizedBox(height: 8), TextField(controller: _medicine, decoration: const InputDecoration(labelText: 'Medicine name (optional)', border: OutlineInputBorder())),
      const SizedBox(height: 10), TextField(controller: _time, decoration: const InputDecoration(labelText: 'Time (24-hour, HH:MM)', border: OutlineInputBorder())),
      const SizedBox(height: 20), SizedBox(height: 64, child: FilledButton(onPressed: _saving ? null : () => _finish(), child: Text(_saving ? 'Saving…' : 'Finish setup', style: const TextStyle(fontSize: 20)))),
      const SizedBox(height: 10), OutlinedButton(onPressed: _saving ? null : () => _finish(demo: true), child: const Text('Load demo profile instead', style: TextStyle(fontSize: 18))),
      const SizedBox(height: 12), const Text('Emergency access stays available. This prototype stores setup information on this device; guardian authentication is required before real family deployment.', textAlign: TextAlign.center),
    ])))),
  );
}

class AppEntry extends ConsumerWidget {
  const AppEntry({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(assistantProvider);
    return ref.read(servicesProvider).isOnboardingComplete ? const Shell() : const OnboardingScreen();
  }
}
