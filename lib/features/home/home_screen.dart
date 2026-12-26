import '../../core/ui.dart';
import '../../data/backup.dart';
import '../sales/quick_sale_sheet.dart';
import 'alerts.dart';

class HomeScreen extends ConsumerStatefulWidget {
  const HomeScreen({super.key, required this.onTab});

  /// Switches the bottom navigation to another tab.
  final ValueChanged<int> onTab;

  @override
  ConsumerState<HomeScreen> createState() => _HomeScreenState();
}

class _HomeScreenState extends ConsumerState<HomeScreen> {
  /// Money figures on the card can be hidden from people at the counter.
  bool _hidden = false;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final now = DateTime.now();
    final today = d.txnsOn(now);
    final access = ref.watch(accessProvider);
    // The shop's own accounts: cash, what is owed to it and what it owes.
    final seesAccounts = access.can(Permission.reports);
    final canSell = access.can(Permission.sell);
    final canBuy = access.can(Permission.buy);
    final alerts = buildAlerts(d, now: now, supplierDebts: seesAccounts);
    final todayDue = today
        .where((t) => t.type == TxnType.sale)
        .fold(0.0, (s, t) => s + t.due);
    final out = d.products.where((p) => p.status == StockStatus.out).length;
    final low = d.products.where((p) => p.status == StockStatus.low).length;
    final address = d.shop?.address.trim() ?? '';

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        toolbarHeight: 68,
        title: InkWell(
          borderRadius: BorderRadius.circular(14),
          onTap: access.isOwner ? () => context.push('/settings/shop') : null,
          child: Row(
            children: [
              Container(
                width: 46,
                height: 46,
                decoration: BoxDecoration(
                  color: AppColors.greenBg,
                  shape: BoxShape.circle,
                  border: Border.all(color: Colors.white, width: 2),
                ),
                child: const Icon(
                  Icons.person_outline,
                  color: AppColors.primaryDark,
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Text(
                      d.shop?.name ?? '',
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: const TextStyle(
                        fontSize: 19,
                        fontWeight: FontWeight.w700,
                        color: AppColors.primaryDeep,
                      ),
                    ),
                    if (address.isNotEmpty)
                      Text(
                        address,
                        maxLines: 1,
                        overflow: TextOverflow.ellipsis,
                        style: AppText.muted.copyWith(
                          fontWeight: FontWeight.w400,
                        ),
                      ),
                  ],
                ),
              ),
            ],
          ),
        ),
        actions: [
          IconButton(
            tooltip: 'মনে রাখি',
            onPressed: () => context.push('/alerts'),
            icon: Badge(
              isLabelVisible: alerts.isNotEmpty,
              label: Text(bn(alerts.length)),
              child: const Icon(Icons.notifications_outlined),
            ),
          ),
          const SizedBox(width: 6),
        ],
      ),
      body: PageList(
        children: [
          _HeroCard(
            sales: today.salesTotal,
            cash: seesAccounts ? d.cashInHand : null,
            due: seesAccounts ? todayDue : null,
            hidden: _hidden,
            onToggle: () => setState(() => _hidden = !_hidden),
            onReport: seesAccounts ? () => widget.onTab(AppTabs.report) : null,
            onCash: () => context.push('/money'),
            onDue: () => widget.onTab(AppTabs.customers),
          ),
          if (canSell) ...[
            const SizedBox(height: 12),
            FilledButton.icon(
              style: FilledButton.styleFrom(
                minimumSize: const Size(64, 64),
                shape: RoundedRectangleBorder(
                  borderRadius: BorderRadius.circular(16),
                ),
                textStyle: const TextStyle(
                  fontFamily: 'HindSiliguri',
                  fontSize: 21,
                  fontWeight: FontWeight.w700,
                ),
              ),
              onPressed: () => context.push('/sale'),
              icon: const Icon(Icons.shopping_cart_outlined, size: 26),
              label: const Text('বিক্রি করি'),
            ),
          ],
          const SizedBox(height: 10),
          _Tiles([
            if (canBuy)
              _Tile(
                'পণ্য কিনি',
                Icons.inventory_2_outlined,
                Tone.blue,
                () => context.push('/purchase'),
              ),
            _Tile(
              'বাকি',
              Icons.south_west,
              Tone.green,
              () => widget.onTab(AppTabs.customers),
            ),
            _Tile(
              'দোকানের খরচ',
              Icons.receipt_long_outlined,
              Tone.amber,
              () => context.push('/expenses'),
            ),
            _Tile(
              'ডিলার',
              Icons.local_shipping_outlined,
              Tone.blue,
              () => context.push('/suppliers'),
            ),
          ]),
          if (canSell)
            Align(
              alignment: Alignment.centerLeft,
              child: TextButton.icon(
                onPressed: () => showQuickSaleSheet(context),
                icon: const Icon(Icons.bolt),
                label: const Text('দ্রুত লিখুন — পণ্য ছাড়া শুধু টাকা'),
              ),
            ),
          if (out + low > 0) ...[
            const SizedBox(height: 4),
            AppCard(
              color: AppColors.amberBg,
              borderColor: AppColors.amberBorder,
              padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
              onTap: () => widget.onTab(AppTabs.stock),
              child: Row(
                children: [
                  const Icon(
                    Icons.receipt_long_outlined,
                    color: AppColors.amber,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${bn(out + low)}টি পণ্য কেনা দরকার',
                          style: const TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w700,
                          ),
                        ),
                        Text(
                          [
                            if (out > 0) '${bn(out)}টি স্টক শেষ',
                            if (low > 0) '${bn(low)}টি স্টক কম',
                          ].join(' · '),
                          style: AppText.muted.copyWith(color: AppColors.text),
                        ),
                      ],
                    ),
                  ),
                  const Icon(Icons.chevron_right, color: AppColors.primaryDark),
                ],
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
          const SizedBox(height: 8),
          SectionHeader(
            'শেষ লেনদেন',
            trailing: TextButton(
              onPressed: () => context.push('/transactions'),
              child: const Text('সব দেখি'),
            ),
          ),
          if (d.txns.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'এখনও কোনো লেনদেন নেই',
                message: canSell
                    ? '"বিক্রি করি" চেপে প্রথম হিসাব লিখুন।'
                    : null,
              ),
            )
          else
            RowGroup(children: [for (final t in d.txns.take(3)) TxnRow(t)]),
        ],
      ),
    );
  }
}

/// Branch indexes of the bottom tabs.
abstract final class AppTabs {
  static const stock = 1;
  static const customers = 2;
  static const report = 3;
}

class _Tile {
  const _Tile(this.label, this.icon, this.tone, this.onTap);
  final String label;
  final IconData icon;
  final Tone tone;
  final VoidCallback onTap;
}

/// Two-column grid of secondary actions.
class _Tiles extends StatelessWidget {
  const _Tiles(this.tiles);
  final List<_Tile> tiles;

  @override
  Widget build(BuildContext context) {
    Widget cell(_Tile t) => Expanded(
      child: AppCard(
        onTap: t.onTap,
        padding: const EdgeInsets.all(10),
        child: Row(
          children: [
            IconBadge(t.icon, tone: t.tone, size: 42),
            const SizedBox(width: 8),
            Expanded(
              child: Text(
                t.label,
                style: const TextStyle(
                  fontSize: 16,
                  fontWeight: FontWeight.w700,
                ),
              ),
            ),
          ],
        ),
      ),
    );
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 10),
            child: IntrinsicHeight(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  cell(tiles[i]),
                  const SizedBox(width: 10),
                  if (i + 1 < tiles.length)
                    cell(tiles[i + 1])
                  else
                    const Spacer(),
                ],
              ),
            ),
          ),
      ],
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
    required this.due,
    required this.hidden,
    required this.onToggle,
    required this.onReport,
    required this.onCash,
    required this.onDue,
  });

  final double sales;

  /// Cash in hand and today's credit; null for staff who may not see the
  /// shop's accounts.
  final double? cash;
  final double? due;
  final bool hidden;
  final VoidCallback onToggle;
  final VoidCallback? onReport;
  final VoidCallback onCash;
  final VoidCallback onDue;

  @override
  Widget build(BuildContext context) {
    String show(double v) => hidden ? '৳ ••••' : taka(v);
    const label = TextStyle(color: Color(0xFFE1FFF2), fontSize: 15);
    Widget figure(String text, String value, {double size = 22}) => Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, maxLines: 1, overflow: TextOverflow.ellipsis, style: label),
        FittedBox(
          fit: BoxFit.scaleDown,
          alignment: Alignment.centerLeft,
          child: Text(
            value,
            style: AppText.moneyHero.copyWith(
              color: Colors.white,
              fontSize: size,
            ),
          ),
        ),
      ],
    );
    return Container(
      decoration: BoxDecoration(
        borderRadius: BorderRadius.circular(23),
        gradient: const LinearGradient(
          colors: [AppColors.primaryDeep, AppColors.primary],
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
        ),
      ),
      padding: const EdgeInsets.fromLTRB(20, 16, 12, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Padding(
                  padding: const EdgeInsets.only(top: 4),
                  child: figure('আজকের বিক্রি', show(sales), size: 32),
                ),
              ),
              Column(
                crossAxisAlignment: CrossAxisAlignment.end,
                children: [
                  if (onReport != null)
                    TextButton(
                      style: TextButton.styleFrom(
                        foregroundColor: Colors.white,
                        textStyle: const TextStyle(
                          fontFamily: 'HindSiliguri',
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      onPressed: onReport,
                      child: const Text('রিপোর্ট'),
                    ),
                  IconButton(
                    tooltip: hidden ? 'টাকার অঙ্ক দেখান' : 'টাকার অঙ্ক লুকান',
                    onPressed: onToggle,
                    color: Colors.white,
                    icon: Icon(
                      hidden
                          ? Icons.visibility_off_outlined
                          : Icons.visibility_outlined,
                    ),
                  ),
                ],
              ),
            ],
          ),
          if (cash != null && due != null) ...[
            const Padding(
              padding: EdgeInsets.only(right: 8, top: 4, bottom: 4),
              child: Divider(color: Color(0x45FFFFFF)),
            ),
            IntrinsicHeight(
              child: Row(
                children: [
                  Expanded(
                    child: InkWell(
                      onTap: onCash,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.symmetric(vertical: 6),
                        child: Row(
                          children: [
                            Expanded(child: figure('ক্যাশে জমা', show(cash!))),
                            const CircleAvatar(
                              radius: 16,
                              backgroundColor: Color(0x23FFFFFF),
                              child: Icon(
                                Icons.edit_outlined,
                                size: 18,
                                color: Colors.white,
                              ),
                            ),
                            const SizedBox(width: 12),
                          ],
                        ),
                      ),
                    ),
                  ),
                  const VerticalDivider(
                    width: 1,
                    thickness: 1,
                    color: Color(0x50FFFFFF),
                  ),
                  Expanded(
                    child: InkWell(
                      onTap: onDue,
                      borderRadius: BorderRadius.circular(12),
                      child: Padding(
                        padding: const EdgeInsets.fromLTRB(16, 6, 8, 6),
                        child: figure('আজকের বাকি', show(due!)),
                      ),
                    ),
                  ),
                ],
              ),
            ),
          ],
        ],
      ),
    );
  }
}
