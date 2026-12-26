import '../../core/ui.dart';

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
        title: const Text('পণ্য'),
        actions: [
          if (canAdd)
            TextButton.icon(
              onPressed: () => context.push('/stock/new'),
              icon: const Icon(Icons.add),
              label: const Text('নতুন পণ্য'),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: all.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: Icons.inventory_2_outlined,
                  title: 'এখনও কোনো পণ্য নেই',
                  message:
                      'দোকানের পণ্য যোগ করলে স্টক ও দামের হিসাব এখানে থাকবে।',
                  actionLabel: canAdd ? 'নতুন পণ্য যোগ করুন' : null,
                  onAction: canAdd ? () => context.push('/stock/new') : null,
                ),
              ),
            )
          : PageList(
              children: [
                SearchField(
                  hint: 'পণ্যের নাম লিখুন',
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
                ChoiceChips<StockStatus?>(
                  segmented: true,
                  options: const [
                    (null, 'সব'),
                    (StockStatus.low, 'স্টক কম'),
                    (StockStatus.out, 'স্টক শেষ'),
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(2, 14, 2, 8),
                  child: Text(
                    '${bn(shown.length)}টি পণ্য',
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                ),
                if (shown.isEmpty)
                  const EmptyState(
                    icon: Icons.search_off,
                    title: 'কোনো পণ্য পাওয়া যায়নি',
                    message: 'অন্য নাম দিয়ে খুঁজুন অথবা ফিল্টার বদলান।',
                  )
                else
                  RowGroup(children: [for (final p in shown) _ProductRow(p)]),
              ],
            ),
    );
  }
}

class _ProductRow extends StatelessWidget {
  const _ProductRow(this.p);
  final Product p;

  @override
  Widget build(BuildContext context) {
    final ok = p.status == StockStatus.ok;
    return InkWell(
      onTap: () => context.push('/stock/${p.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 8, 12),
        child: Row(
          children: [
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    p.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  Text(
                    '${taka(p.salePrice)} / ${p.unit}',
                    style: AppText.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              maxWidth: 120,
              children: [
                if (p.status == StockStatus.out)
                  Figure(
                    'স্টক শেষ',
                    style: AppText.money.copyWith(color: AppColors.red),
                  )
                else
                  Figure(
                    '${qty(p.stock)} ${p.unit}',
                    style: AppText.money.copyWith(
                      color: ok ? AppColors.primaryDark : AppColors.amber,
                    ),
                  ),
                if (p.status == StockStatus.low)
                  Figure(
                    'কম আছে',
                    style: AppText.muted.copyWith(color: AppColors.amber),
                  ),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
