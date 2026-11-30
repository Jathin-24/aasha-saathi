import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/theme.dart';

/// Button press = explicit request (5s cancel window, then simulated alerts).
/// Voice-detected concern = asks first; silence is recorded as an UNCONFIRMED concern, never as consent.
class EmergencyScreen extends ConsumerStatefulWidget {
  const EmergencyScreen({super.key});
  @override
  ConsumerState<EmergencyScreen> createState() => _EmergencyScreenState();
}

class _EmergencyScreenState extends ConsumerState<EmergencyScreen> {
  Timer? _t; int _secs = 0; String _mode = 'idle'; String _kind = ''; String _result = '';

  @override
  void dispose() { _t?.cancel(); super.dispose(); }

  void _begin(String mode, String kind) {
    _t?.cancel();
    setState(() { _mode = mode; _kind = kind; _secs = mode == 'voice' ? 15 : 5; _result = ''; });
    _t = Timer.periodic(const Duration(seconds: 1), (t) { setState(() => _secs--); if (_secs <= 0) { t.cancel(); _expire(); } });
  }

  void _reset() { _t?.cancel(); ref.read(assistantProvider).pendingEmergencyKind = null; setState(() => _mode = 'idle'); }

  Future<void> _send() async {
    final s = ref.read(servicesProvider);
    _t?.cancel();
    await s.createEmergency(_kind, userConfirmed: true);
    _reset();
    setState(() => _result = 'Help request recorded. Family alerts were SIMULATED. No real call or message was made.');
    ref.read(assistantProvider).refresh();
  }

  Future<void> _expire() async {
    if (_mode == 'button') { await _send(); return; }
    await ref.read(servicesProvider).log('emergency', 'Unconfirmed concern: no reply ($_kind)', detail: 'No alert sent. Silence is not consent.');
    _reset();
    setState(() => _result = 'No reply received. Noted as an unconfirmed concern. If you need help, press the red button.');
    ref.read(assistantProvider).refresh();
  }

  Future<void> _cancel() async {
    await ref.read(servicesProvider).cancelEmergency();
    _reset(); setState(() => _result = 'Cancelled.'); ref.read(assistantProvider).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(assistantProvider); final s = ref.read(servicesProvider); final t = Theme.of(context).textTheme;
    final pend = a.pendingEmergencyKind;
    if (pend != null && _mode == 'idle') WidgetsBinding.instance.addPostFrameCallback((_) { if (mounted && _mode == 'idle') _begin('voice', pend); });
    final history = s.activity().where((e) => e.type == 'emergency').take(10).toList();
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Emergency', style: t.headlineMedium),
      const SizedBox(height: 12),
      if (_mode == 'idle') Semantics(button: true, label: 'I need help',
        child: SizedBox(height: 140, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.emergency), onPressed: () => _begin('button', 'user_pressed_help'),
          child: const Text('I NEED HELP', style: TextStyle(fontSize: 32, fontWeight: FontWeight.bold))))),
      if (_mode != 'idle') Card(color: AppColors.emergency.withOpacity(.1), child: Padding(padding: const EdgeInsets.all(20), child: Column(children: [
        Text(_mode == 'voice' ? 'Do you need help now?' : 'Sending help request…', style: t.titleLarge),
        Text('$_secs', style: const TextStyle(fontSize: 72, fontWeight: FontWeight.bold, color: AppColors.emergency)),
        SizedBox(width: double.infinity, child: FilledButton(style: FilledButton.styleFrom(backgroundColor: AppColors.emergency), onPressed: _send, child: Text(_mode == 'voice' ? 'Yes, send help now' : 'Send now'))),
        const SizedBox(height: 12),
        SizedBox(width: double.infinity, child: OutlinedButton(style: OutlinedButton.styleFrom(minimumSize: const Size(64, 64), textStyle: const TextStyle(fontSize: 22)), onPressed: _cancel, child: const Text('Cancel'))),
      ]))),
      if (_result.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text(_result, style: t.bodyLarge))),
      const SizedBox(height: 8),
      Text('Contacts', style: t.titleLarge),
      for (final g in s.guardians()) ListTile(leading: Icon(g.isEmergency ? Icons.local_hospital : Icons.person), title: Text(g.name, style: t.bodyLarge), subtitle: Text(g.isEmergency ? 'Emergency contact' : g.relation)),
      Text('Prototype: calls, messages and location sharing are simulated and labelled.', style: t.bodyMedium?.copyWith(fontSize: 14)),
      const SizedBox(height: 12),
      Text('Recent events', style: t.titleLarge),
      for (final e in history) ListTile(dense: true, title: Text(e.title), subtitle: Text('${e.at.hour.toString().padLeft(2, '0')}:${e.at.minute.toString().padLeft(2, '0')}${e.simulated ? '  • simulated' : ''}')),
      if (history.isEmpty) Text('No emergency events.', style: t.bodyMedium),
    ]);
  }
}
