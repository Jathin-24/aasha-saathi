import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aasha_saathi/app/app.dart';
import 'package:aasha_saathi/app/providers.dart';
import 'package:aasha_saathi/services/core_services.dart';
import 'package:aasha_saathi/services/store.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();
  testWidgets('onboarding demo profile opens all five primary destinations', (tester) async {
    final services = AppServices(MemoryStore());
    await tester.pumpWidget(ProviderScope(
      overrides: [servicesProvider.overrideWithValue(services)],
      child: const AashaSaathiApp(),
    ));
    await tester.pumpAndSettle();
    expect(find.text('Welcome to Aasha Saathi'), findsOneWidget);
    await tester.tap(find.text('Load demo profile instead'));
    await tester.pumpAndSettle();
    expect(find.text('Home'), findsOneWidget);
    expect(find.text('Medicine'), findsOneWidget);
    expect(find.text('Scam Check'), findsOneWidget);
    expect(find.text('Emergency'), findsOneWidget);
    expect(find.text('Guardian'), findsOneWidget);
  });
}
