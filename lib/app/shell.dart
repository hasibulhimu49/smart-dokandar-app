import '../core/ui.dart';

/// Bottom navigation frame around the five main tabs.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  /// Branch index of the report tab, hidden from staff without that right.
  static const reportTab = 3;

  static const _tabs = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home, 'হিসাব'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'পণ্য'),
    (Icons.people_outline, Icons.people, 'কাস্টমার'),
    (Icons.insert_chart_outlined, Icons.insert_chart, 'রিপোর্ট'),
    (Icons.menu, Icons.menu, 'আরও'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saveFailed = ref.watch(saveFailedProvider);
    final seesReports = ref.watch(accessProvider).can(Permission.reports);
    // Branches shown on the bar, in order.
    final shown = [
      for (var i = 0; i < _tabs.length; i++)
        if (i != reportTab || seesReports) i,
    ];
    final current = shown.indexOf(shell.currentIndex);
    return PopScope(
      // Back on any other tab returns to the home tab before leaving the app.
      canPop: shell.currentIndex == 0,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) shell.goBranch(0);
      },
      child: Scaffold(
        body: shell,
        bottomNavigationBar: Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            if (saveFailed)
              Material(
                color: AppColors.redBg,
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(16, 4, 8, 4),
                  child: Row(
                    children: [
                      const Icon(Icons.error_outline, color: AppColors.redText),
                      const SizedBox(width: 8),
                      const Expanded(
                        child: Text(
                          'শেষ পরিবর্তনটি ফোনে সেভ হয়নি',
                          style: TextStyle(color: AppColors.redText),
                        ),
                      ),
                      TextButton(
                        onPressed: ref.read(ledgerProvider.notifier).retrySave,
                        child: const Text('আবার চেষ্টা'),
                      ),
                    ],
                  ),
                ),
              ),
            const Divider(),
            NavigationBar(
              selectedIndex: current < 0 ? 0 : current,
              onDestinationSelected: (i) => shell.goBranch(
                shown[i],
                initialLocation: shown[i] == shell.currentIndex,
              ),
              destinations: [
                for (final i in shown)
                  NavigationDestination(
                    icon: Icon(_tabs[i].$1),
                    selectedIcon: Icon(_tabs[i].$2),
                    label: _tabs[i].$3,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
