import '../core/ui.dart';

/// Bottom navigation frame around the five main tabs.
class AppShell extends ConsumerWidget {
  const AppShell({super.key, required this.shell});
  final StatefulNavigationShell shell;

  static const _tabs = <(IconData, IconData, String)>[
    (Icons.home_outlined, Icons.home, 'হিসাব'),
    (Icons.inventory_2_outlined, Icons.inventory_2, 'মাল'),
    (Icons.person_outline, Icons.person, 'বাকি'),
    (Icons.local_shipping_outlined, Icons.local_shipping, 'পাইকার'),
    (Icons.menu, Icons.menu, 'আরও'),
  ];

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final saveFailed = ref.watch(saveFailedProvider);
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
              selectedIndex: shell.currentIndex,
              onDestinationSelected: (i) =>
                  shell.goBranch(i, initialLocation: i == shell.currentIndex),
              destinations: [
                for (final (icon, selected, label) in _tabs)
                  NavigationDestination(
                    icon: Icon(icon),
                    selectedIcon: Icon(selected),
                    label: label,
                  ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
