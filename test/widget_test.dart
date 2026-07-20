import 'package:drift/native.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:lifeos/app/app.dart';
import 'package:lifeos/core/database/app_database.dart';
import 'package:lifeos/core/providers.dart';

/// Widget tests never touch the real on-device database — path_provider has
/// no platform channel handler in plain `flutter test`, so
/// getApplicationDocumentsDirectory() would hang forever. Overriding
/// appDatabaseProvider with an in-memory instance sidesteps that entirely.
ProviderScope _appUnderTest() {
  return ProviderScope(
    overrides: [
      appDatabaseProvider.overrideWithValue(AppDatabase(NativeDatabase.memory())),
    ],
    child: const LifeOSApp(),
  );
}

/// Drift schedules a zero-duration Timer when a stream query is torn down.
/// If that happens during flutter_test's automatic post-callback disposal,
/// the leak checker flags it as "pending after widget tree was disposed".
/// Unmounting ourselves and pumping once more lets it fire inside the test.
Future<void> _unmountCleanly(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(Duration.zero);
}

void main() {
  testWidgets('LifeOS boots to the Contracts tab with empty state', (tester) async {
    await tester.pumpWidget(_appUnderTest());
    await tester.pumpAndSettle();

    expect(find.text('Contracts'), findsWidgets);
    expect(find.textContaining('No contracts yet'), findsOneWidget);

    await _unmountCleanly(tester);
  });

  testWidgets('bottom navigation switches to Timeline and Vault tabs', (tester) async {
    await tester.pumpWidget(_appUnderTest());
    await tester.pumpAndSettle();

    await tester.tap(find.text('Timeline'));
    await tester.pumpAndSettle();
    expect(find.textContaining('Nothing recorded yet'), findsOneWidget);

    await tester.tap(find.text('Vault'));
    await tester.pumpAndSettle();
    expect(find.text('Discipline Vault'), findsOneWidget);

    await _unmountCleanly(tester);
  });
}
