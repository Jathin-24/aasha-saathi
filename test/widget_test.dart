import 'package:flutter_test/flutter_test.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:aasha_saathi/app/app.dart';
import 'package:aasha_saathi/app/providers.dart';
import 'package:aasha_saathi/services/core_services.dart';
import 'package:aasha_saathi/services/store.dart';

void main() {
  testWidgets('Aasha Saathi app launches successfully',
      (WidgetTester tester) async {
    final services = AppServices(MemoryStore());

    await tester.pumpWidget(
      ProviderScope(
        overrides: [
          servicesProvider.overrideWithValue(services),
        ],
        child: const AashaSaathiApp(),
      ),
    );

    await tester.pumpAndSettle();

    expect(find.byType(AashaSaathiApp), findsOneWidget);
  });
}
