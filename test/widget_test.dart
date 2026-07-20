import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';

import 'package:lifeos/app/app.dart';

void main() {
  testWidgets('LifeOS foundation boots without crashing', (tester) async {
    await tester.pumpWidget(const ProviderScope(child: LifeOSApp()));
    await tester.pumpAndSettle();

    expect(find.text('LifeOS — Foundation'), findsOneWidget);
  });
}
