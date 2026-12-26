import '../../core/ui.dart';
import 'stock_sheets.dart';

enum _MoveFilter { all, incoming, outgoing }

class ProductDetailScreen extends ConsumerStatefulWidget {
  const ProductDetailScreen({super.key, required this.id});
  final String id;

  @override
  ConsumerState<ProductDetailScreen> createState() =>
      _ProductDetailScreenState();
}

class _ProductDetailScreenState extends ConsumerState<ProductDetailScreen> {
  _MoveFilter _filter = _MoveFilter.all;

  Future<void> _delete(Product p) async {
    final yes = await confirmDialog(
      context,
      title: '${p.name} মুছবেন?',
      message: 'পণ্যটি ও এর স্টকের ইতিহাস মুছে যাবে। আগের বিক্রি ও কেনার লেনদেন থেকে যাবে।',
      confirmLabel: 'মুছে ফেলুন',
      destructive: true,
    );
    if (!yes || !mounted) return;
    await ref.read(ledgerProvider.notifier).removeProduct(p.id);
    if (mounted) {
      showSnack(context, '${p.name} মুছে ফেলা হয়েছে');
      context.pop();
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canBuy = access.can(Permission.buy);
    final p = d.product(widget.id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: const Center(
          child: EmptyState(
            icon: Icons.inventory_2_outlined,
            title: 'এই পণ্যটি আর তালিকায় নেই',
          ),
        ),
      );
    }
    final supplier = d.supplier(p.supplierId);
    final allMoves = d.movesOf(p.id);
    // Stock left after each movement, walking back from the current stock.
    final after = <String, double>{};
    var running = p.stock;
    for (final m in allMoves) {
      after[m.id] = running;
      running -= m.qty;
    }
    final moves = allMoves
        .where(
          (m) => switch (_filter) {
            _MoveFilter.all => true,
            _MoveFilter.incoming => m.qty > 0,
            _MoveFilter.outgoing => m.qty < 0,
          },
        )
        .toList();
    final untilAlert = p.stock - p.alertLevel;

    return Scaffold(
      appBar: AppBar(
        title: const Text('পণ্যের বিস্তারিত'),
        actions: [
          if (access.can(Permission.price))
            IconButton(
              tooltip: 'তথ্য বদলান',
              onPressed: () => context.push('/stock/${p.id}/edit'),
              icon: const Icon(Icons.edit_outlined),
            ),
          if (access.can(Permission.delete))
            PopupMenuButton<String>(
              onSelected: (_) => _delete(p),
              itemBuilder: (_) => const [
                PopupMenuItem(value: 'delete', child: Text('মুছে ফেলুন')),
              ],
            ),
        ],
      ),
      body: PageList(
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  p.name,
                  style: const TextStyle(
                    fontSize: 22,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                const SizedBox(height: 8),
                const Text('বর্তমানে দোকানে আছে', style: AppText.label),
                Row(
                  crossAxisAlignment: CrossAxisAlignment.end,
                  children: [
                    Flexible(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.bottomLeft,
                        child: Text(
                          '${qty(p.stock)} ${p.unit}',
                          style: AppText.moneyHero.copyWith(
                            fontSize: 36,
                            color: p.status.tone.color,
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(width: 8),
                    Padding(
                      padding: const EdgeInsets.only(bottom: 10),
                      child: StatusChip(switch (p.status) {
                        StockStatus.ok => 'পর্যাপ্ত স্টক আছে',
                        StockStatus.low => 'স্টক কমে গেছে',
                        StockStatus.out => 'স্টক শেষ',
                      }, tone: p.status.tone),
                    ),
                  ],
                ),
                Text(
                  'মজুদ পণ্যের কেনা দাম: ${taka(p.stockValue)}',
                  style: AppText.muted,
                ),
                if (canBuy) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => showAddStockSheet(context, p),
                          icon: const Icon(Icons.add),
                          label: const FittedBox(child: Text('স্টক তুলুন')),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: OutlinedButton.icon(
                          onPressed: () => showAdjustStockSheet(context, p),
                          icon: const Icon(Icons.tune),
                          label: const FittedBox(child: Text('সমন্বয়')),
                        ),
                      ),
                    ],
                  ),
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow('বিক্রির দাম', '${taka(p.salePrice)} / ${p.unit}'),
                InfoRow('কেনার দাম', '${taka(p.buyPrice)} / ${p.unit}'),
                InfoRow(
                  'প্রতি ${p.unit}-এ লাভ',
                  '${taka(p.margin, signed: true)} (${bn(p.marginPercent.toStringAsFixed(0))}%)',
                  valueColor: p.margin >= 0
                      ? AppColors.primaryDark
                      : AppColors.red,
                ),
                InfoRow(
                  'সতর্কতা মাত্রা',
                  p.alertLevel > 0
                      ? '${qty(p.alertLevel)} ${p.unit}'
                      : 'ঠিক করা নেই',
                ),
                if (p.alertLevel > 0 && untilAlert > 0)
                  Align(
                    alignment: Alignment.centerRight,
                    child: Text(
                      'আর ${qty(untilAlert)} ${p.unit} কমলে সংকেত আসবে',
                      style: AppText.muted,
                    ),
                  ),
              ],
            ),
          ),
          if (supplier != null) ...[
            const SizedBox(height: 12),
            RowGroup(
              children: [
                MenuRow(
                  icon: Icons.local_shipping_outlined,
                  tone: Tone.blue,
                  title: supplier.name,
                  subtitle:
                      'প্রধান ডিলার • দেনা ${taka(d.partyDue(supplier.id))}',
                  onTap: () => context.push('/suppliers/${supplier.id}'),
                ),
              ],
            ),
          ],
          const SizedBox(height: 8),
          const SectionHeader('পণ্যের আসা-যাওয়া', icon: Icons.swap_vert),
          ChoiceChips<_MoveFilter>(
            options: const [
              (_MoveFilter.all, 'সব'),
              (_MoveFilter.incoming, 'এসেছে'),
              (_MoveFilter.outgoing, 'গেছে'),
            ],
            selected: _filter,
            onSelected: (v) => setState(() => _filter = v),
          ),
          const SizedBox(height: 10),
          if (moves.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.swap_vert,
                title: 'কোনো নড়াচড়া নেই',
              ),
            )
          else
            RowGroup(
              children: [
                for (final m in moves)
                  InkWell(
                    onTap: m.txnId == null
                        ? null
                        : () => context.push('/transactions/${m.txnId}'),
                    child: Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          IconBadge(
                            m.qty > 0 ? Icons.south_west : Icons.north_east,
                            tone: m.qty > 0 ? Tone.green : Tone.red,
                            size: 40,
                          ),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  [
                                    m.reason.label,
                                    if (m.note.isNotEmpty) m.note,
                                  ].join(' — '),
                                  maxLines: 1,
                                  overflow: TextOverflow.ellipsis,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(bnDateTime(m.date), style: AppText.muted),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Trailing(
                            children: [
                              Figure(
                                '${m.qty > 0 ? '+' : '-'}${qty(m.qty.abs())} ${p.unit}',
                                style: AppText.money.copyWith(
                                  color: m.qty > 0
                                      ? AppColors.primaryDark
                                      : AppColors.red,
                                ),
                              ),
                              Figure(
                                'অবশিষ্ট: ${qty(after[m.id] ?? 0)}',
                                style: AppText.muted,
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
        ],
      ),
    );
  }
}
