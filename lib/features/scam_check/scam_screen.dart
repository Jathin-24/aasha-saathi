import 'dart:async';
import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:receive_sharing_intent/receive_sharing_intent.dart';
import '../../app/providers.dart';
import '../../core/theme.dart';

class ScamScreen extends ConsumerStatefulWidget {
  const ScamScreen({super.key});
  @override
  ConsumerState<ScamScreen> createState() => _ScamScreenState();
}

class _ScamScreenState extends ConsumerState<ScamScreen> {
  final _c = TextEditingController();
  Map<String, dynamic>? _res;
  StreamSubscription<List<SharedMediaFile>>? _shareSub;

  @override
  void initState() {
    super.initState();
    if (!kIsWeb) {
      _shareSub = ReceiveSharingIntent.instance.getMediaStream().listen(_acceptShared, onError: (_) {});
      ReceiveSharingIntent.instance.getInitialMedia().then(_acceptShared).catchError((_) {});
    }
  }

  void _acceptShared(List<SharedMediaFile> files) {
    final text = files.map((f) => (f.message?.trim().isNotEmpty == true ? f.message!.trim() : f.path.trim())).where((v) => v.isNotEmpty).join('\n');
    if (text.isNotEmpty && mounted) {
      setState(() { _c.text = text; _res = null; });
      ref.read(sharedMessageProvider.notifier).state = text;
      ReceiveSharingIntent.instance.reset();
    }
  }

  @override
  void dispose() { _shareSub?.cancel(); _c.dispose(); super.dispose(); }

  Future<void> _check() async {
    if (_c.text.trim().isEmpty) return;
    final r = await ref.read(servicesProvider).dispatch('check_suspicious_message', {'text': _c.text});
    setState(() => _res = r);
    ref.read(sharedMessageProvider.notifier).state = null;
    ref.read(assistantProvider).refresh();
  }

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    final risk = _res?['risk'] as String?;
    final (title, color) = switch (risk) {
      'suspicious' => ('Suspicious', AppColors.emergency),
      'needsVerification' => ('Needs further verification', Colors.orange.shade800),
      _ => ('Safe-looking; verify independently', AppColors.forest),
    };
    return ListView(padding: const EdgeInsets.all(20), children: [
      Text('Scam Check', style: t.headlineMedium),
      Text('Paste or type the message you received.', style: t.bodyLarge),
      const SizedBox(height: 12),
      TextField(controller: _c, maxLines: 5, style: t.bodyMedium, decoration: const InputDecoration(border: OutlineInputBorder(), hintText: 'Paste message here')),
      const SizedBox(height: 12),
      FilledButton.icon(onPressed: _check, icon: const Icon(Icons.shield), label: const Text('Check message')),
      if (_res != null) Card(color: color.withOpacity(.1), child: Padding(padding: const EdgeInsets.all(20), child: Column(crossAxisAlignment: CrossAxisAlignment.start, children: [
        Text(title, style: t.titleLarge?.copyWith(color: color)),
        const SizedBox(height: 8),
        for (final r in (_res!['reasons'] as List)) Text('• ${_reasonText(r as String)}', style: t.bodyMedium),
        const SizedBox(height: 8),
        Text(risk == 'suspicious' ? 'Do not click links or share OTP. Ask your family. If money was lost, call 1930.' : 'No checker is perfect. Verify the sender independently.', style: t.bodyLarge),
        if (risk == 'suspicious') Text('[SIMULATED] Guardian alert logged (nothing was actually sent).', style: t.bodyMedium?.copyWith(fontSize: 14)),
      ]))),
    ]);
  }

  static String _reasonText(String k) => const {
        'otp_request': 'Asks for an OTP or PIN', 'kyc_request': 'Mentions KYC update', 'account_block': 'Threatens to block your account',
        'prize_lottery': 'Claims a prize or lottery', 'urgent_payment': 'Pushes urgent payment', 'short_url': 'Uses a shortened link',
        'unknown_link': 'Contains a link', 'credential_request': 'Asks for passwords or card details',
      }[k] ?? k;
}
