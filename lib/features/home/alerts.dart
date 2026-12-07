import '../../core/ui.dart';

/// Something on the dashboard that needs the shopkeeper's attention.
class ShopAlert {
  const ShopAlert({
    required this.icon,
    required this.tone,
    required this.title,
    required this.subtitle,
    required this.actionLabel,
    required this.route,
  });

  final IconData icon;
  final Tone tone;
  final String title;
  final String subtitle;
  final String actionLabel;
  final String route;
}

/// Customers are reminded once a due is this many days old.
const overdueDays = 7;

/// Derives alerts from the ledger, most urgent first.
///
/// What the shop owes its suppliers is left out when [supplierDebts] is
/// false, for staff who may not see the shop's accounts.
List<ShopAlert> buildAlerts(
  LedgerData d, {
  DateTime? now,
  bool supplierDebts = true,
}) {
  final today = now ?? DateTime.now();
  final alerts = <ShopAlert>[];

  for (final p in d.products.where((p) => p.status == StockStatus.out)) {
    alerts.add(
      ShopAlert(
        icon: Icons.inventory_2_outlined,
        tone: Tone.red,
        title: '${p.name} শেষ হয়ে গেছে',
        subtitle: 'দোকানে আর মজুদ নেই',
        actionLabel: 'স্টক তুলুন',
        route: '/stock/${p.id}',
      ),
    );
  }

  final overdue = <(Party, double, int)>[];
  for (final c in d.customers) {
    final due = d.partyDue(c.id);
    final since = d.dueSince(c.id);
    if (due <= 0 || since == null) continue;
    final days = dayStart(today).difference(dayStart(since)).inDays;
    if (days >= overdueDays) overdue.add((c, due, days));
  }
  overdue.sort((a, b) => b.$3.compareTo(a.$3));
  for (final (c, due, days) in overdue) {
    alerts.add(
      ShopAlert(
        icon: Icons.person_outline,
        tone: Tone.amber,
        title: '${c.name}-এর ${bn(days)} দিনের বাকি আছে',
        subtitle: 'বাকি টাকা: ${taka(due)}',
        actionLabel: 'তাগাদা',
        route: '/customers/${c.id}',
      ),
    );
  }

  for (final s in supplierDebts ? d.suppliers : const <Party>[]) {
    final due = d.partyDue(s.id);
    if (due <= 0) continue;
    alerts.add(
      ShopAlert(
        icon: Icons.local_shipping_outlined,
        tone: Tone.blue,
        title: '${s.name}-কে ${taka(due)} দিতে হবে',
        subtitle: 'পাইকারের দেনা বাকি',
        actionLabel: 'টাকা দিন',
        route: '/suppliers/${s.id}',
      ),
    );
  }

  for (final p in d.products.where((p) => p.status == StockStatus.low)) {
    alerts.add(
      ShopAlert(
        icon: Icons.inventory_2_outlined,
        tone: Tone.amber,
        title: '${p.name} কমে গেছে',
        subtitle: 'মাত্র ${qty(p.stock)} ${p.unit} বাকি',
        actionLabel: 'স্টক দেখুন',
        route: '/stock/${p.id}',
      ),
    );
  }
  return alerts;
}

class AlertRow extends StatelessWidget {
  const AlertRow(this.alert, {super.key});
  final ShopAlert alert;

  @override
  Widget build(BuildContext context) {
    final a = alert;
    return InkWell(
      onTap: () => context.push(a.route),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(a.icon, tone: a.tone, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    a.title,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(a.subtitle, style: AppText.muted),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              maxWidth: 96,
              children: [StatusChip(a.actionLabel, tone: a.tone)],
            ),
          ],
        ),
      ),
    );
  }
}

class AlertsScreen extends ConsumerWidget {
  const AlertsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final alerts = buildAlerts(
      ref.watch(ledgerProvider),
      supplierDebts: ref.watch(accessProvider).can(Permission.reports),
    );
    return Scaffold(
      appBar: AppBar(title: const Text('নজর দেওয়ার মতো')),
      body: alerts.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.check_circle_outline,
                title: 'সব ঠিক আছে',
                message: 'এই মুহূর্তে নজর দেওয়ার মতো কিছু নেই।',
              ),
            )
          : PageList(
              children: [
                RowGroup(children: [for (final a in alerts) AlertRow(a)]),
              ],
            ),
    );
  }
}
