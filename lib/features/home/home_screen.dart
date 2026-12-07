import '../../core/ui.dart';
import '../../data/backup.dart';
import '../sales/quick_sale_sheet.dart';
import 'alerts.dart';

class HomeScreen extends ConsumerWidget {
  const HomeScreen({super.key, required this.onTab});

  /// Switches the bottom navigation to another tab.
  final ValueChanged<int> onTab;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final now = DateTime.now();
    final today = d.txnsOn(now);
    final access = ref.watch(accessProvider);
    // The shop's own accounts: cash, what is owed to it and what it owes.
    final seesAccounts = access.can(Permission.reports);
    final canSell = access.can(Permission.sell);
    final canBuy = access.can(Permission.buy);
    final alerts = buildAlerts(d, now: now, supplierDebts: seesAccounts);
    final hour = now.hour;
    final greeting = hour < 12
        ? 'সুপ্রভাত'
        : (hour < 17 ? 'শুভ দুপুর' : 'শুভ সন্ধ্যা');

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Row(
          children: [
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: Image.asset(
                'assets/images/logo.png',
                width: 36,
                height: 36,
                fit: BoxFit.cover,
                cacheWidth: 108,
                excludeFromSemantics: true,
                errorBuilder: (_, _, _) =>
                    const Icon(Icons.storefront, color: AppColors.primary),
              ),
            ),
            const SizedBox(width: 10),
            Expanded(
              child: Text(
                d.shop?.name ?? '',
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
              ),
            ),
          ],
        ),
        actions: [
          IconButton(
            tooltip: 'নজর দেওয়ার মতো',
            onPressed: () => context.push('/alerts'),
            icon: Badge(
              isLabelVisible: alerts.isNotEmpty,
              label: Text(bn(alerts.length)),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: PageList(
        children: [
          Text(
            '$greeting 👋',
            style: const TextStyle(
              color: AppColors.primaryDark,
              fontWeight: FontWeight.w600,
            ),
          ),
          Wrap(
            alignment: WrapAlignment.spaceBetween,
            crossAxisAlignment: WrapCrossAlignment.center,
            spacing: 12,
            children: [
              const Text(
                'আজকের হিসাব',
                style: TextStyle(fontSize: 26, fontWeight: FontWeight.w700),
              ),
              Text(
                '${bnDate(now, year: false)} • ${bnWeekday(now)}',
                style: AppText.muted,
              ),
            ],
          ),
          const SizedBox(height: 12),
          _HeroCard(
            sales: today.salesTotal,
            cash: seesAccounts ? d.cashInHand : null,
            onCash: seesAccounts ? () => context.push('/money') : null,
          ),
          if (seesAccounts) ...[
            const SizedBox(height: 12),
            IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    child: MetricCard(
                      label: 'কাস্টমারের কাছে পাব',
                      value: taka(d.totalCustomerDue),
                      tone: Tone.green,
                      icon: Icons.arrow_upward,
                      note: '${bn(d.customersWithDue)} জন বাকিদার',
                      onTap: () => onTab(2),
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: MetricCard(
                      label: 'পাইকারকে দিতে হবে',
                      value: taka(d.totalSupplierDue),
                      tone: Tone.red,
                      icon: Icons.arrow_downward,
                      note: '${bn(d.suppliersWithDue)} জন পাইকার',
                      onTap: () => onTab(3),
                    ),
                  ),
                ],
              ),
            ),
          ],
          if (canSell || canBuy) ...[
            const SizedBox(height: 16),
            Row(
              children: [
                if (canSell)
                  Expanded(
                    child: FilledButton.icon(
                      onPressed: () => context.push('/sale'),
                      icon: const Icon(Icons.add_circle_outline),
                      label: const FittedBox(child: Text('নতুন বিক্রি')),
                    ),
                  ),
                if (canSell && canBuy) const SizedBox(width: 12),
                if (canBuy)
                  Expanded(
                    child: OutlinedButton.icon(
                      onPressed: () => context.push('/purchase'),
                      icon: const Icon(Icons.add_shopping_cart),
                      label: const FittedBox(child: Text('মাল কিনি')),
                    ),
                  ),
              ],
            ),
          ],
          if (canSell) ...[
            const SizedBox(height: 10),
            FilledButton.tonalIcon(
              onPressed: () => showQuickSaleSheet(context),
              icon: const Icon(Icons.bolt),
              label: const FittedBox(
                child: Text('দ্রুত লিখুন — মাল ছাড়া শুধু টাকা'),
              ),
            ),
          ],
          if (access.isOwner && backupDue(d, now: now)) ...[
            const SizedBox(height: 12),
            _BackupReminder(
              last: d.settings.lastBackup,
              now: now,
              onLater: () => ref
                  .read(ledgerProvider.notifier)
                  .updateSettings(
                    d.settings.copyWith(
                      backupSnoozedUntil: DateTime.now().add(
                        const Duration(days: 1),
                      ),
                    ),
                  ),
            ),
          ],
          if (alerts.isNotEmpty) ...[
            const SizedBox(height: 12),
            SectionHeader(
              'নজর দেওয়ার মতো',
              icon: Icons.warning_amber_rounded,
              trailing: alerts.length > 3
                  ? TextButton(
                      onPressed: () => context.push('/alerts'),
                      child: Text('সবগুলো (${bn(alerts.length)})'),
                    )
                  : null,
            ),
            RowGroup(children: [for (final a in alerts.take(3)) AlertRow(a)]),
          ],
          const SizedBox(height: 12),
          SectionHeader(
            'আজকের লেনদেন',
            icon: Icons.receipt_long_outlined,
            trailing: TextButton(
              onPressed: () => context.push('/transactions'),
              child: const Text('সব দেখুন'),
            ),
          ),
          if (today.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'আজ এখনও কোনো লেনদেন হয়নি',
                message: canSell
                    ? 'উপরের "নতুন বিক্রি" বা "দ্রুত লিখুন" চেপে প্রথম হিসাব লিখুন।'
                    : null,
              ),
            )
          else
            RowGroup(children: [for (final t in today.take(6)) TxnRow(t)]),
          if (today.length > 6)
            TextButton(
              onPressed: () => context.push('/transactions'),
              child: Text('আরও ${bn(today.length - 6)}টি লেনদেন দেখুন'),
            ),
        ],
      ),
    );
  }
}

/// Reminds the owner that the ledger lives only on this phone.
class _BackupReminder extends StatelessWidget {
  const _BackupReminder({
    required this.last,
    required this.now,
    required this.onLater,
  });

  final DateTime? last;
  final DateTime now;
  final VoidCallback onLater;

  @override
  Widget build(BuildContext context) {
    final l = last;
    final days = l == null ? 0 : now.difference(l).inDays;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 6),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              const IconBadge(
                Icons.sd_storage_outlined,
                tone: Tone.amber,
                size: 40,
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      l == null
                          ? 'হিসাবের ব্যাকআপ রাখা হয়নি'
                          : 'শেষ ব্যাকআপ ${bn(days)} দিন আগে',
                      style: const TextStyle(fontWeight: FontWeight.w700),
                    ),
                    const Text(
                      'হিসাব শুধু এই ফোনে আছে। ফোন হারালে বা নষ্ট হলে সব হারাবে। একটি ব্যাকআপ ফাইল রেখে দিন।',
                      style: AppText.muted,
                    ),
                  ],
                ),
              ),
            ],
          ),
          Align(
            alignment: Alignment.centerRight,
            child: Wrap(
              spacing: 4,
              children: [
                TextButton(onPressed: onLater, child: const Text('পরে')),
                TextButton(
                  onPressed: () => context.push('/settings/backup'),
                  child: const Text('ব্যাকআপ রাখুন'),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _HeroCard extends StatelessWidget {
  const _HeroCard({
    required this.sales,
    required this.cash,
    required this.onCash,
  });

  final double sales;

  /// Cash in hand; null for staff who may not see the shop's accounts.
  final double? cash;
  final VoidCallback? onCash;

  @override
  Widget build(BuildContext context) {
    Widget figure(
      String label,
      String value,
      IconData icon,
      CrossAxisAlignment a,
    ) => Column(
      crossAxisAlignment: a,
      children: [
        Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Icon(icon, size: 16, color: Colors.white70),
            const SizedBox(width: 4),
            Flexible(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: const TextStyle(color: Colors.white, fontSize: 14),
              ),
            ),
          ],
        ),
        FittedBox(
          fit: BoxFit.scaleDown,
          child: Text(
            value,
            style: AppText.moneyHero.copyWith(color: Colors.white),
          ),
        ),
      ],
    );
    return Material(
      borderRadius: BorderRadius.circular(16),
      clipBehavior: Clip.antiAlias,
      color: AppColors.primaryDark,
      child: InkWell(
        onTap: onCash,
        child: Ink(
          decoration: const BoxDecoration(
            gradient: LinearGradient(
              colors: [AppColors.primary, AppColors.primaryDark],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          padding: const EdgeInsets.all(18),
          child: Row(
            children: [
              Expanded(
                child: figure(
                  'আজকের মোট বিক্রি',
                  taka(sales),
                  Icons.trending_up,
                  CrossAxisAlignment.start,
                ),
              ),
              if (cash != null) ...[
                Container(
                  width: 1,
                  height: 44,
                  margin: const EdgeInsets.symmetric(horizontal: 12),
                  color: Colors.white24,
                ),
                Expanded(
                  child: figure(
                    'হাতে নগদ টাকা',
                    taka(cash!),
                    Icons.account_balance_wallet_outlined,
                    CrossAxisAlignment.end,
                  ),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
