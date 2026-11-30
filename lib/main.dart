import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:hive_flutter/hive_flutter.dart';
import 'app/app.dart';
import 'services/notification_service.dart';
import 'app/providers.dart';
import 'services/core_services.dart';
import 'services/demo_seed.dart';
import 'services/store.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();
  try { await NotificationService.instance.initialize(); } catch (_) { /* in-app reminder fallback remains available */ }
  Store store;
  try {
    await Hive.initFlutter();
    store = await HiveStore.open(collections);
  } catch (_) { store = MemoryStore(); } // storage failure: run in-memory
  final services = AppServices(store);
  if (services.isOnboardingComplete) {
    await DemoSeed.ensureToday(services);
    try { await NotificationService.instance.scheduleMedicines(services.medicines(), language: services.profile().language, mealReminders: services.profile().mealReminders, dailySummary: services.profile().dailySummary); } catch (_) {}
  }
  runApp(ProviderScope(overrides: [servicesProvider.overrideWithValue(services)], child: const AashaSaathiApp()));
}
