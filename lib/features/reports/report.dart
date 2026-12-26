import '../../core/ui.dart';

class ProductSale {
  const ProductSale(this.name, this.unit, this.qty, this.amount);
  final String name;
  final String unit;
  final double qty;
  final double amount;
}

/// Figures for one period. Profit is estimated the way the shopkeeper thinks
/// about it: sales minus goods bought minus expenses in the same period.
class Report {
  const Report({
    required this.sales,
    required this.purchases,
    required this.expenses,
    required this.saleCount,
    required this.creditGiven,
    required this.top,
    this.quickCount = 0,
    this.quickSales = 0,
  });

  final double sales;
  final double purchases;
  final double expenses;
  final int saleCount;
  final double creditGiven;
  final List<ProductSale> top;

  /// Sales written by amount alone; they are in [sales] but not in [top].
  final int quickCount;
  final double quickSales;

  double get profit => sales - purchases - expenses;
  bool get isEmpty => sales == 0 && purchases == 0 && expenses == 0;
}

Report buildReport(LedgerData d, DateTime from, DateTime to) {
  final txns = d.txnsBetween(from, to);
  final byProduct = <String, ProductSale>{};
  var credit = 0.0;
  var count = 0;
  var quickCount = 0;
  var quickSales = 0.0;
  for (final t in txns.where((t) => t.type == TxnType.sale)) {
    count++;
    credit += t.due;
    if (t.items.isEmpty) {
      quickCount++;
      quickSales += t.total;
    }
    for (final i in t.items) {
      final prev = byProduct[i.productId];
      byProduct[i.productId] = ProductSale(
        i.name,
        i.unit,
        (prev?.qty ?? 0) + i.qty,
        (prev?.amount ?? 0) + i.total,
      );
    }
  }
  final top = byProduct.values.toList()
    ..sort((a, b) => b.amount.compareTo(a.amount));
  return Report(
    sales: txns.salesTotal,
    purchases: txns.purchaseTotal,
    expenses: txns.expenseTotal,
    saleCount: count,
    creditGiven: credit,
    top: top.take(3).toList(),
    quickCount: quickCount,
    quickSales: quickSales,
  );
}

enum _Range { today, week, month, custom }

class ReportScreen extends ConsumerStatefulWidget {
  const ReportScreen({super.key});

  @override
  ConsumerState<ReportScreen> createState() => _ReportScreenState();
}

class _ReportScreenState extends ConsumerState<ReportScreen> {
  _Range _range = _Range.today;
  DateTimeRange? _custom;

  (DateTime, DateTime) _bounds(DateTime now) {
    final today = dayStart(now);
    final tomorrow = today.add(const Duration(days: 1));
    return switch (_range) {
      _Range.today => (today, tomorrow),
      _Range.week => (today.subtract(const Duration(days: 6)), tomorrow),
      _Range.month => (DateTime(now.year, now.month), tomorrow),
      _Range.custom => (
        dayStart(_custom!.start),
        dayStart(_custom!.end).add(const Duration(days: 1)),
      ),
    };
  }

  Future<void> _pickCustom() async {
    final now = DateTime.now();
    final picked = await showDateRangePicker(
      context: context,
      firstDate: DateTime(now.year - 5),
      lastDate: now,
      initialDateRange: _custom,
      helpText: 'সময় বেছে নিন',
      saveText: 'দেখুন',
    );
    if (picked != null) {
      setState(() {
        _custom = picked;
        _range = _Range.custom;
      });
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final (from, to) = _bounds(DateTime.now());
    final r = buildReport(d, from, to);
    final lastDay = to.subtract(const Duration(days: 1));
    final rangeText = sameDay(from, lastDay)
        ? bnDate(from)
        : '${bnDate(from, year: false)} – ${bnDate(lastDay)}';

    final gain = r.profit >= 0;

    return Scaffold(
      appBar: AppBar(titleSpacing: 16, title: const Text('রিপোর্ট')),
      body: PageList(
        children: [
          ChoiceChips<_Range>(
            segmented: true,
            options: const [
              (_Range.today, 'আজ'),
              (_Range.week, 'গত ৭ দিন'),
              (_Range.month, 'এই মাস'),
              (_Range.custom, 'অন্য সময়'),
            ],
            selected: _range,
            onSelected: (v) {
              if (v == _Range.custom) {
                _pickCustom();
              } else {
                setState(() => _range = v);
              }
            },
          ),
          const SizedBox(height: 8),
          Text(rangeText, style: AppText.muted),
          const SizedBox(height: 8),
          Container(
            decoration: BoxDecoration(
              borderRadius: BorderRadius.circular(18),
              gradient: LinearGradient(
                colors: gain
                    ? const [AppColors.primaryDeep, AppColors.primary]
                    : const [AppColors.redText, AppColors.red],
                begin: Alignment.topLeft,
                end: Alignment.bottomRight,
              ),
            ),
            padding: const EdgeInsets.fromLTRB(18, 14, 18, 14),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  gain ? 'আনুমানিক লাভ' : 'আনুমানিক ক্ষতি',
                  style: const TextStyle(
                    color: Colors.white,
                    fontSize: 16,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    taka(r.profit.abs()),
                    style: AppText.moneyHero.copyWith(
                      fontSize: 32,
                      color: Colors.white,
                    ),
                  ),
                ),
                const Padding(
                  padding: EdgeInsets.symmetric(vertical: 8),
                  child: Divider(color: Color(0x45FFFFFF)),
                ),
                Row(
                  children: [
                    const Expanded(
                      child: Text(
                        'মোট বিক্রি',
                        style: TextStyle(color: Colors.white, fontSize: 16),
                      ),
                    ),
                    const SizedBox(width: 12),
                    Flexible(
                      child: Figure(
                        taka(r.sales),
                        style: AppText.money.copyWith(
                          color: Colors.white,
                          fontSize: 18,
                        ),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          if (r.isEmpty)
            const Padding(
              padding: EdgeInsets.only(top: 12),
              child: AppCard(
                child: EmptyState(
                  icon: Icons.bar_chart,
                  title: 'এই সময়ে কোনো হিসাব নেই',
                  message:
                      'বিক্রি, কেনা বা খরচ লিখলে এখানে লাভের হিসাব দেখা যাবে।',
                ),
              ),
            )
          else ...[
            const SectionHeader('লাভের হিসাব'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  InfoRow('মোট বিক্রি (${bn(r.saleCount)}টি)', taka(r.sales)),
                  InfoRow(
                    'বাদ: পণ্য কেনা',
                    taka(-r.purchases),
                    valueColor: AppColors.red,
                  ),
                  InfoRow(
                    'বাদ: দোকানের খরচ',
                    taka(-r.expenses),
                    valueColor: AppColors.red,
                  ),
                  const Divider(height: 16),
                  InfoRow(
                    gain ? 'আনুমানিক লাভ' : 'আনুমানিক ক্ষতি',
                    taka(r.profit, signed: true),
                    bold: true,
                    valueColor: gain ? AppColors.primaryDark : AppColors.red,
                  ),
                  if (r.creditGiven > 0)
                    InfoRow(
                      'এর মধ্যে বাকিতে বিক্রি',
                      taka(r.creditGiven),
                      valueColor: AppColors.amber,
                    ),
                ],
              ),
            ),
            if (r.quickCount > 0) ...[
              const SizedBox(height: 12),
              ToneBanner(
                tone: Tone.grey,
                icon: Icons.info_outline,
                text:
                    '${bn(r.quickCount)}টি বিক্রি (${taka(r.quickSales)}) পণ্যের তালিকা ছাড়া লেখা। এগুলো মোট বিক্রিতে আছে, কিন্তু কোন পণ্য কত বিক্রি হলো সেই হিসাবে নেই।',
              ),
            ],
            if (r.top.isNotEmpty) ...[
              const SectionHeader('বেশি বিক্রি হওয়া পণ্য'),
              RowGroup(
                children: [
                  for (final p in r.top)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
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
                                  '${qty(p.qty)} ${p.unit} বিক্রি',
                                  style: AppText.muted,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Trailing(
                            children: [
                              Figure(
                                taka(p.amount),
                                style: AppText.money.copyWith(
                                  color: AppColors.primaryDark,
                                ),
                              ),
                            ],
                          ),
                        ],
                      ),
                    ),
                ],
              ),
            ],
          ],
        ],
      ),
    );
  }
}
