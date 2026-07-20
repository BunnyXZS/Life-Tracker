import 'package:flutter/material.dart';

import '../modules/contracts/contracts_page.dart';
import '../modules/finance/finance_page.dart';
import '../modules/goals/goals_page.dart';
import '../modules/journal/journal_page.dart';
import '../modules/timeline/timeline_page.dart';

/// Phase 2 navigation shell: Contracts (the core loop), Timeline (the
/// historical record), Finance, Goals, Journal. Vault is folded into the
/// Contracts app bar rather than given its own tab — it's small and
/// tightly coupled to contract stakes. See docs/ARCHITECTURE.md §14.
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
    FinancePage(),
    GoalsPage(),
    JournalPage(),
  ];

  @override
  Widget build(BuildContext context) {
    final outline = Theme.of(context).colorScheme.outline;
    return Scaffold(
      body: IndexedStack(index: _index, children: _pages),
      bottomNavigationBar: DecoratedBox(
        decoration: BoxDecoration(border: Border(top: BorderSide(color: outline))),
        child: NavigationBar(
          selectedIndex: _index,
          onDestinationSelected: (i) => setState(() => _index = i),
          destinations: const [
            NavigationDestination(
              icon: Icon(Icons.handshake_outlined),
              selectedIcon: Icon(Icons.handshake),
              label: 'Contracts',
            ),
            NavigationDestination(
              icon: Icon(Icons.receipt_long_outlined),
              selectedIcon: Icon(Icons.receipt_long),
              label: 'Timeline',
            ),
            NavigationDestination(
              icon: Icon(Icons.payments_outlined),
              selectedIcon: Icon(Icons.payments),
              label: 'Finance',
            ),
            NavigationDestination(
              icon: Icon(Icons.flag_outlined),
              selectedIcon: Icon(Icons.flag),
              label: 'Goals',
            ),
            NavigationDestination(
              icon: Icon(Icons.edit_note_outlined),
              selectedIcon: Icon(Icons.edit_note),
              label: 'Journal',
            ),
          ],
        ),
      ),
    );
  }
}

/// ContractsPage and the new module pages own their own Scaffold/AppBar
/// (several need app-bar actions); Timeline doesn't, so this wraps it
/// consistently with the others.
class _ScaffoldedPage extends StatelessWidget {
  final String title;
  final Widget child;

  const _ScaffoldedPage({required this.title, required this.child});

  @override
  Widget build(BuildContext context) {
    return Scaffold(appBar: AppBar(title: Text(title)), body: child);
  }
}
