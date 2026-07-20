import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../core/providers.dart';
import 'home_shell.dart';

class LifeOSApp extends ConsumerStatefulWidget {
  const LifeOSApp({super.key});

  @override
  ConsumerState<LifeOSApp> createState() => _LifeOSAppState();
}

class _LifeOSAppState extends ConsumerState<LifeOSApp> {
  @override
  void initState() {
    super.initState();
    // Catch up any period boundaries that passed while the app was closed.
    // Temporary until real background scheduling exists (§13).
    Future.microtask(() => ref.read(contractEngineProvider).evaluateAll());
  }

  @override
  Widget build(BuildContext context) {
    // Touching these providers here keeps the Event Bus subscribers alive
    // for the whole app lifetime, not just when a screen that happens to
    // read them is on screen.
    ref.watch(timelineProjectorProvider);
    ref.watch(rewardPenaltyEngineProvider);

    return MaterialApp(
      title: 'LifeOS',
      theme: ThemeData(colorSchemeSeed: Colors.indigo, useMaterial3: true),
      darkTheme: ThemeData(
        colorSchemeSeed: Colors.indigo,
        brightness: Brightness.dark,
        useMaterial3: true,
      ),
      home: const HomeShell(),
    );
  }
}
