import '../../core/ui.dart';
import 'expense.dart';
import 'txn_filter.dart';

/// Every entry in the ledger, searchable and filterable.
class TransactionsScreen extends ConsumerStatefulWidget {
  const TransactionsScreen({super.key});

  @override
  ConsumerState<TransactionsScreen> createState() => _TransactionsScreenState();
}

class _TransactionsScreenState extends ConsumerState<TransactionsScreen> {
  static const _pageSize = 60;

  /// How many rows are built; grows when the user asks for more.
  int _limit = _pageSize;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canSell = access.can(Permission.sell);
    final canBuy = access.can(Permission.buy);
    final canExpense = access.can(Permission.expense);
    final filter = ref.watch(txnFilterProvider);
    void setFilter(TxnFilter f) {
      setState(() => _limit = _pageSize);
      ref.read(txnFilterProvider.notifier).set(f);
    }

    final shown = filter.apply(d.txns);
    final moneyIn = shown.moneyIn;
    final moneyOut = shown.moneyOut;
    final net = moneyIn - moneyOut;

    // Group consecutive entries by calendar day.
    final groups = <(DateTime, List<Txn>)>[];
    for (final t in shown.take(_limit)) {
      if (groups.isEmpty || !sameDay(groups.last.$1, t.date)) {
        groups.add((t.date, [t]));
      } else {
        groups.last.$2.add(t);
      }
    }

    return Scaffold(
      appBar: AppBar(
        title: const Text('সব লেনদেন'),
        actions: [
          IconButton(
            tooltip: 'ফিল্টার',
            onPressed: () async {
              final f = await showFilterSheet(context, filter, d.txns);
              if (f != null) setFilter(f);
            },
            icon: Badge(
              isLabelVisible: filter.activeCount > 0,
              label: Text(bn(filter.activeCount)),
              child: const Icon(Icons.tune),
            ),
          ),
          const SizedBox(width: 4),
        ],
      ),
      body: PageList(
        children: [
          SearchField(
            hint: 'লেনদেন খুঁজুন (নাম, পণ্য বা মেমো নম্বর)',
            onChanged: (v) => setFilter(filter.copyWith(query: v)),
          ),
          const SizedBox(height: 10),
          ChoiceChips<Period>(
            options: [for (final p in Period.values) (p, p.label)],
            selected: filter.period,
            onSelected: (p) => setFilter(filter.copyWith(period: p)),
          ),
          const SizedBox(height: 4),
          ChoiceChips<TxnKind>(
            options: [
              for (final k in TxnKind.values)
                (k, k == TxnKind.all ? 'সব' : k.label),
            ],
            selected: filter.kind,
            onSelected: (k) => setFilter(filter.copyWith(kind: k)),
          ),
          if (filter.method != null)
            Align(
              alignment: Alignment.centerLeft,
              child: InputChip(
                label: Text('মাধ্যম: ${filter.method!.label}'),
                onDeleted: () => setFilter(filter.copyWith(anyMethod: true)),
              ),
            ),
          const SizedBox(height: 10),
          if (shown.isNotEmpty)
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  InfoRow(
                    'মোট জমা',
                    taka(moneyIn, signed: true),
                    valueColor: AppColors.primaryDark,
                  ),
                  InfoRow(
                    'মোট খরচ / প্রদান',
                    taka(-moneyOut),
                    valueColor: AppColors.red,
                  ),
                  const Divider(height: 16),
                  InfoRow(
                    'নিট ক্যাশ',
                    taka(net, signed: true),
                    bold: true,
                    valueColor: net >= 0
                        ? AppColors.primaryDark
                        : AppColors.red,
                  ),
                ],
              ),
            ),
          if (shown.isEmpty) ...[
            EmptyState(
              icon: Icons.receipt_long_outlined,
              title: d.txns.isEmpty
                  ? 'এখনও কোনো লেনদেন হয়নি'
                  : 'এই বাছাইয়ে কোনো লেনদেন নেই',
              message: d.txns.isEmpty
                  ? (canSell || canBuy || canExpense
                        ? 'নিচে থেকে সরাসরি নতুন হিসাব যোগ করুন।'
                        : null)
                  : 'সময়কাল বা ধরন বদলে আবার দেখুন।',
            ),
            if (d.txns.isNotEmpty && filter.period != Period.all)
              Center(
                child: TextButton(
                  onPressed: () =>
                      setFilter(filter.copyWith(period: Period.all)),
                  child: const Text('সব সময়ের হিসাব দেখুন'),
                ),
              ),
            if (canSell || canBuy || canExpense) ...[
              const SectionHeader('দ্রুত হিসাব যোগ করুন'),
              RowGroup(
                children: [
                  if (canSell)
                    MenuRow(
                      icon: Icons.shopping_bag_outlined,
                      title: 'পণ্য বিক্রি',
                      subtitle: 'নগদ ও বাকি বিক্রি',
                      onTap: () => context.push('/sale'),
                    ),
                  if (canBuy)
                    MenuRow(
                      icon: Icons.local_shipping_outlined,
                      tone: Tone.blue,
                      title: 'পণ্য কেনা',
                      subtitle: 'ডিলারের চালান এন্ট্রি',
                      onTap: () => context.push('/purchase'),
                    ),
                  if (canExpense)
                    MenuRow(
                      icon: Icons.receipt_long_outlined,
                      tone: Tone.red,
                      title: 'দোকানের খরচ',
                      subtitle: 'ভাড়া, বিল বা অন্যান্য',
                      onTap: () => showExpenseSheet(context),
                    ),
                ],
              ),
            ],
          ],
          for (final (day, list) in groups) ...[
            SectionHeader(
              '${bnDay(day)}${sameDay(day, DateTime.now()) ? ' (${bnDate(day, year: false)})' : ''}',
              trailing: Text(
                '${bn(list.length)}টি লেনদেন',
                style: AppText.muted,
              ),
            ),
            RowGroup(children: [for (final t in list) TxnRow(t)]),
          ],
          if (shown.length > _limit)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: OutlinedButton(
                onPressed: () => setState(() => _limit += _pageSize),
                child: Text('আরও ${bn(shown.length - _limit)}টি লেনদেন দেখান'),
              ),
            ),
        ],
      ),
    );
  }
}
