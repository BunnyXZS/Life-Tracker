import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';

class LifeOSApp extends ConsumerWidget {
  const LifeOSApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    // Touching this provider here ensures the Timeline projector is
    // listening for the whole app lifetime, not just when a screen
    // that happens to read it is on screen.
    ref.watch(timelineProjectorProvider);

    return MaterialApp(
      title: 'LifeOS',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const _FoundationHomePage(),
    );
  }
}

/// Placeholder home screen for the Phase 0 foundation — proves the
/// database/event bus/timeline plumbing works end to end. Replace with the
/// real navigation shell once module UIs exist.
class _FoundationHomePage extends StatelessWidget {
  const _FoundationHomePage();

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('LifeOS — Foundation')),
      body: const Center(
        child: Padding(
          padding: EdgeInsets.all(24),
          child: Text(
            'Phase 0 foundation is wired up:\n'
            '• Local SQLite database (Drift)\n'
            '• Append-only Events log\n'
            '• Event Bus + Timeline projector\n\n'
            'Next: build Contracts + Habits + Vault module UIs.',
            textAlign: TextAlign.center,
          ),
        ),
      ),
    );
  }
}
