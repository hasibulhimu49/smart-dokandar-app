import '../../core/ui.dart';
import 'stock_sheets.dart';

/// The stock tab: every product with its quantity and status.
class StockScreen extends ConsumerStatefulWidget {
  const StockScreen({super.key});

  @override
  ConsumerState<StockScreen> createState() => _StockScreenState();
}

class _StockScreenState extends ConsumerState<StockScreen> {
  String _query = '';
  StockStatus? _filter;

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canBuy = access.can(Permission.buy);
    final canAdd = canBuy || access.can(Permission.price);
    final all = d.products;
    int count(StockStatus s) => all.where((p) => p.status == s).length;
    final q = _query.trim().toLowerCase();
    final shown =
        all
            .where(
              (p) =>
                  (_filter == null || p.status == _filter) &&
                  (q.isEmpty || p.name.toLowerCase().contains(q)),
            )
            .toList()
          ..sort((a, b) {
            final byStatus = b.status.index.compareTo(a.status.index);
            return byStatus != 0 ? byStatus : a.name.compareTo(b.name);
          });

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: const Text('মালের হিসাব'),
        actions: [
          if (canAdd)
            TextButton.icon(
              onPressed: () => context.push('/stock/new'),
              icon: const Icon(Icons.add),
              label: const Text('নতুন মাল'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: all.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'এখনও কোনো মাল নেই',
                  message:
                      'দোকানের মাল যোগ করলে স্টক ও দামের হিসাব এখানে থাকবে।',
                  actionLabel: canAdd ? 'নতুন মাল যোগ করুন' : null,
                  onAction: canAdd ? () => context.push('/stock/new') : null,
                ),
              ),
            )
          : PageList(
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'মোট মাল',
                          value: '${bn(all.length)}টি',
                          tone: Tone.grey,
                        ),
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: MetricCard(
                          label: 'কম / শেষ',
                          value: '${bn(d.lowStock.length)}টি',
                          tone: d.lowStock.isEmpty ? Tone.grey : Tone.amber,
                        ),
                      ),
                      // What the stock cost is part of the shop's accounts.
                      if (access.can(Permission.reports)) ...[
                        const SizedBox(width: 8),
                        Expanded(
                          child: MetricCard(
                            label: 'মোট মূল্য',
                            value: taka(d.stockValue),
                            tone: Tone.grey,
                          ),
                        ),
                      ],
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                SearchField(
                  hint: 'মাল খুঁজুন (চাল, ডাল, চিনি...)',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                ChoiceChips<StockStatus?>(
                  options: [
                    (null, 'সব মাল (${bn(all.length)})'),
                    (StockStatus.low, 'কমতি (${bn(count(StockStatus.low))})'),
                    (StockStatus.out, 'শেষ (${bn(count(StockStatus.out))})'),
                    (StockStatus.ok, 'পর্যাপ্ত (${bn(count(StockStatus.ok))})'),
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 10),
                if (shown.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off,
                    title: 'কোনো মাল পাওয়া যায়নি',
                    message: 'অন্য নাম দিয়ে খুঁজুন অথবা ফিল্টার বদলান।',
                  )
                else
                  RowGroup(
                    children: [
                      for (final p in shown)
                        _ProductRow(p, canAddStock: canBuy),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.p, {required this.canAddStock});
  final Product p;
  final bool canAddStock;

  @override
  Widget build(BuildContext context) {
    return InkWell(
      onTap: () => context.push('/stock/${p.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Avatar(p.name, tone: p.status.tone),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    'বিক্রয়: ${taka(p.salePrice)} / ${p.unit}',
                    style: AppText.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              maxWidth: 100,
              children: [
                Figure(
                  '${qty(p.stock)} ${p.unit}',
                  style: AppText.money.copyWith(color: p.status.tone.color),
                ),
                StatusChip(p.status.label, tone: p.status.tone),
              ],
            ),
            if (canAddStock)
              IconButton(
                tooltip: 'স্টক তুলুন',
                onPressed: () => showAddStockSheet(context, p),
                icon: const Icon(
                  Icons.add_box_outlined,
                  color: AppColors.primary,
                ),
              ),
          ],
        ),
      ),
    );
  }
}
