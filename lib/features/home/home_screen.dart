import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../../app/providers.dart';
import '../../core/theme.dart';
import '../../localization/strings.dart';
import '../demo/demo_panel.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key});
  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  final _text = TextEditingController();
  @override
  void dispose() { _text.dispose(); super.dispose(); }

  @override
  Widget build(BuildContext context) {
    final a = ref.watch(assistantProvider);
    final p = ref.read(servicesProvider).profile();
    final lang = AppLang.values.firstWhere((l) => l.code == p.language, orElse: () => AppLang.en);
    final t = Theme.of(context).textTheme;
    final micSize = MediaQuery.sizeOf(context).width < 600 ? 140.0 : 160.0;
    return ListView(padding: const EdgeInsets.all(20), children: [
      Row(children: [
        GestureDetector(
          onLongPress: () => showModalBottomSheet(context: context, isScrollControlled: true, builder: (_) => const DemoPanel()),
          child: Semantics(label: 'Aasha Saathi', child: Text('Aasha Saathi', style: t.titleLarge?.copyWith(color: AppColors.forest))),
        ),
        const Spacer(),
        Chip(label: Text(tr(lang, 'demo_mode')), avatar: const Icon(Icons.science_outlined)),
      ]),
      const SizedBox(height: 12),
      Text('${p.name}', style: t.headlineMedium),
      Text(tr(lang, 'greeting'), style: t.bodyLarge),
      const SizedBox(height: 24),
      Center(child: Semantics(
        button: true, label: tr(lang, 'tap_to_speak'),
        child: InkWell(
          customBorder: const CircleBorder(), onTap: a.conversationMode ? null : a.listen,
          child: AnimatedContainer(duration: const Duration(milliseconds: 300), width: micSize, height: micSize,
            decoration: BoxDecoration(shape: BoxShape.circle, color: a.listening ? AppColors.gold : AppColors.forest,
                boxShadow: a.listening ? [BoxShadow(color: AppColors.gold.withOpacity(.5), blurRadius: 30, spreadRadius: 8)] : null),
            child: Icon(a.listening ? Icons.hearing : Icons.mic, size: 72, color: Colors.white)),
        ),
      )),
      const SizedBox(height: 12),
      Center(child: Text(a.listening ? tr(lang, 'listening') : a.speaking ? '🔊 …' : tr(lang, 'tap_to_speak'), style: t.bodyMedium)),
      const SizedBox(height: 12),
      Center(child: FilledButton.icon(
        onPressed: a.conversationMode ? a.stopConversation : a.startConversation,
        icon: Icon(a.conversationMode ? Icons.stop_circle_outlined : Icons.forum_outlined),
        label: Text(a.conversationMode ? 'Stop Conversation' : 'Start Conversation'),
        style: FilledButton.styleFrom(backgroundColor: a.conversationMode ? AppColors.emergency : AppColors.forest),
      )),
      Center(child: Padding(
        padding: const EdgeInsets.only(top: 6),
        child: Text('Keeps listening between replies while this screen stays open.', textAlign: TextAlign.center, style: t.bodySmall),
      )),
      if (a.status.isNotEmpty) Padding(padding: const EdgeInsets.only(top: 8), child: Text(a.status, style: t.bodyMedium?.copyWith(color: AppColors.emergency))),
      const SizedBox(height: 16),
      if (a.transcript.isNotEmpty) Card(child: Padding(padding: const EdgeInsets.all(16), child: Text('“${a.transcript}”', style: t.bodyMedium))),
      if (a.response.isNotEmpty) Card(color: AppColors.forest.withOpacity(.08), child: Padding(padding: const EdgeInsets.all(20), child: Text(a.response, style: t.bodyLarge))),
      const SizedBox(height: 12),
      Row(children: [
        Expanded(child: TextField(controller: _text, style: t.bodyMedium, decoration: const InputDecoration(hintText: 'Type here if you prefer', border: OutlineInputBorder()), onSubmitted: _send)),
        const SizedBox(width: 8),
        IconButton.filled(iconSize: 32, onPressed: () => _send(_text.text), icon: const Icon(Icons.send), tooltip: 'Send'),
      ]),
      const SizedBox(height: 8),
      Text('Voice: automatic fallback. External actions are always labelled simulated.', style: t.bodyMedium?.copyWith(fontSize: 14)),
    ]);
  }

  void _send(String v) { if (v.trim().isEmpty) return; _text.clear(); ref.read(assistantProvider).process(v.trim()); }
}
