import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../features/emergency/emergency_screen.dart';
import '../features/guardian/guardian_screen.dart';
import '../features/home/home_screen.dart';
import '../features/medicine/medicine_screen.dart';
import '../features/scam_check/scam_screen.dart';
import '../localization/strings.dart';
import 'providers.dart';

/// Exactly five primary destinations. Bottom bar on narrow screens, rail on wide.
class Shell extends ConsumerStatefulWidget {
  const Shell({super.key});
  @override
  ConsumerState<Shell> createState() => _ShellState();
}

class _ShellState extends ConsumerState<Shell> {
  int _i = 0;
  @override
  void initState() { super.initState(); WidgetsBinding.instance.addPostFrameCallback((_) => ref.read(assistantProvider).startReminders()); }
  static const _keys = ['home', 'medicine', 'scam', 'emergency', 'guardian'];
  static const _icons = [Icons.home_rounded, Icons.medication_rounded, Icons.shield_rounded, Icons.emergency_rounded, Icons.family_restroom_rounded];

  Widget _page(int i, AppLang lang) => switch (i) {
        0 => const HomeScreen(),
        1 => const MedicineScreen(),
        2 => const ScamScreen(),
        3 => const EmergencyScreen(),
        _ => const GuardianScreen(),
      };

  @override
  Widget build(BuildContext context) {
    ref.watch(assistantProvider); // rebuild on data/language changes
    ref.listen<String?>(sharedMessageProvider, (prev, next) { if (next != null && next.isNotEmpty) setState(() => _i = 2); });
    ref.listen<AssistantController>(assistantProvider, (prev, next) {
      if (next.pendingEmergencyKind != null && prev?.pendingEmergencyKind != next.pendingEmergencyKind) setState(() => _i = 3);
    });
    final code = ref.read(servicesProvider).profile().language;
    final lang = AppLang.values.firstWhere((l) => l.code == code, orElse: () => AppLang.en);
    final wide = MediaQuery.sizeOf(context).width >= 840;
    final body = Center(child: ConstrainedBox(constraints: const BoxConstraints(maxWidth: 720), child: IndexedStack(index: _i, children: [for (var k = 0; k < 5; k++) _page(k, lang)])));
    if (wide) {
      return Scaffold(body: Row(children: [
        NavigationRail(selectedIndex: _i, labelType: NavigationRailLabelType.all, onDestinationSelected: (v) => setState(() => _i = v),
            destinations: [for (var k = 0; k < 5; k++) NavigationRailDestination(icon: Icon(_icons[k], size: 32), label: Text(tr(lang, _keys[k])))]),
        Expanded(child: body),
      ]));
    }
    return Scaffold(
      body: SafeArea(child: body),
      bottomNavigationBar: NavigationBar(selectedIndex: _i, onDestinationSelected: (v) => setState(() => _i = v),
          destinations: [for (var k = 0; k < 5; k++) NavigationDestination(icon: Icon(_icons[k], size: 30), label: tr(lang, _keys[k]))]),
    );
  }
}
