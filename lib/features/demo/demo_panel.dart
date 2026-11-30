import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../models/models.dart';
import '../../services/notification_service.dart';

/// Hidden panel (long-press logo). Every item runs through the same engine/services as real input.
class DemoPanel extends ConsumerWidget {
  const DemoPanel({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final a = ref.read(assistantProvider); final s = ref.read(servicesProvider);
    Widget item(String label, Future<void> Function() run) => ListTile(
          title: Text(label, style: const TextStyle(fontSize: 20)), trailing: const Icon(Icons.play_arrow),
          onTap: () async { Navigator.pop(context); await run(); });
    return SafeArea(child: ListView(shrinkWrap: true, children: [
      const Padding(padding: EdgeInsets.all(16), child: Text('Demo Mode (simulated inputs)', style: TextStyle(fontSize: 22, fontWeight: FontWeight.bold))),
      item('1. Greeting', () => a.process('Good morning')),
      item('2. Medicine reminder', () => a.process('Please remind me about my medicine schedule')),
      item('3. Confirm medicine taken', () => a.process('Aasha, naa BP tablet teesukunna')),
      item('4. Missed medicine', () async {
        final m = Medicine(name: 'Demo evening tablet', kind: 'other', times: []);
        await s.saveMedicine(m); await s.ensureDose(m, s.now().subtract(const Duration(hours: 2)));
        await a.process('I forgot a tablet, did I miss any?');
      }),
      item('5. Feeling lonely', () => a.process('I am feeling lonely')),
      item('6. Hanuman Chalisa', () => a.process('Read Hanuman Chalisa')),
      item('7. Gita verse', () => a.process('Tell me a Gita verse')),
      item('8. Suspicious OTP message', () => a.process('Your SBI account will be blocked. Share OTP now http://bit.ly/abc')),
      item('9. KYC scam', () => a.process('KYC expired, update PAN now http://bit.ly/kyc1')),
      item('10. Chest pain', () => a.process('I have chest pain')),
      item('11. Dizziness', () => a.process('mujhe chakkar aa raha hai')),
      item('12. Guardian summary', () => a.process('Give me my daily summary')),
      item('13. Reset demo data', () async { await s.dispatch('reset_demo_data', {}); await NotificationService.instance.scheduleMedicines(s.medicines(), language: s.profile().language, mealReminders: s.profile().mealReminders, dailySummary: s.profile().dailySummary); a.response = ''; a.transcript = ''; a.refresh(); }),
    ]));
  }
}
