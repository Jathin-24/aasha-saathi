import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import '../core/theme.dart';
import 'providers.dart';
import '../features/onboarding/onboarding_screen.dart';

class AashaSaathiApp extends ConsumerWidget {
  const AashaSaathiApp({super.key});
  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(assistantProvider);
    final p = ref.read(servicesProvider).profile();
    return MaterialApp(
      title: 'Aasha Saathi', debugShowCheckedModeBanner: false,
      theme: buildTheme(highContrast: p.highContrast), darkTheme: buildTheme(brightness: Brightness.dark),
      builder: (c, child) => MediaQuery(data: MediaQuery.of(c).copyWith(textScaler: TextScaler.linear(p.textScale)), child: child!),
      home: const AppEntry(),
    );
  }
}
