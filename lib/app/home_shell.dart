import 'package:flutter/material.dart';

import '../modules/contracts/contracts_page.dart';
import '../modules/timeline/timeline_page.dart';
import '../modules/vault/vault_page.dart';

/// Phase 1 navigation shell: Contracts (the core loop), Timeline (the
/// historical record), Vault (stakes at risk). See docs/ARCHITECTURE.md §14.
class HomeShell extends StatefulWidget {
  const HomeShell({super.key});

  @override
  State<HomeShell> createState() => _HomeShellState();
}

class _HomeShellState extends State<HomeShell> {
  int _index = 0;

  static const _pages = [
    ContractsPage(),
    _ScaffoldedPage(title: 'Timeline', child: TimelinePage()),
    _ScaffoldedPage(title: 'Vault', child: VaultPage()),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: NavigationBar(
        selectedIndex: _index,
        onDestinationSelected: (i) => setState(() => _index = i),
        destinations: const [
          NavigationDestination(icon: Icon(Icons.handshake_outlined), label: 'Contracts'),
          NavigationDestination(icon: Icon(Icons.timeline), label: 'Timeline'),
          NavigationDestination(icon: Icon(Icons.savings_outlined), label: 'Vault'),
        ],
      ),
    );
  }
}

/// ContractsPage owns its own Scaffold/AppBar (it needs app-bar actions);
/// the other tabs don't, so this wraps them consistently.
class _ScaffoldedPage extends StatelessWidget {
  final String title;
  final Widget child;

  const _ScaffoldedPage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(title)), body: child);
  }
}
