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
  _Range _range = _Range.month;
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
    final low = d.lowStock;

    return Scaffold(
      appBar: AppBar(title: const Text('ব্যবসার রিপোর্ট')),
      body: PageList(
        children: [
          ChoiceChips<_Range>(
            options: [
              (_Range.today, 'আজ'),
              (_Range.week, 'গত ৭ দিন'),
              (_Range.month, 'এই মাস'),
              (
                _Range.custom,
                _custom == null ? 'সময় বেছে নিন' : 'বাছাই করা সময়',
              ),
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
          const SizedBox(height: 6),
          Text(rangeText, style: AppText.muted),
          const SizedBox(height: 10),
          if (r.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.bar_chart,
                title: 'এই সময়ে কোনো হিসাব নেই',
                message: 'বিক্রি, কেনা বা খরচ লিখলে এখানে লাভ-ক্ষতির চিত্র দেখা যাবে।',
              ),
            )
          else ...[
            AppCard(
              color: r.profit >= 0 ? AppColors.greenBg : AppColors.redBg,
              borderColor: r.profit >= 0
                  ? AppColors.greenBorder
                  : AppColors.redBorder,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  SizedBox(
                    width: double.infinity,
                    child: Wrap(
                      alignment: WrapAlignment.spaceBetween,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      spacing: 8,
                      runSpacing: 4,
                      children: [
                        Text(
                          r.profit >= 0 ? 'আনুমানিক লাভ' : 'আনুমানিক ক্ষতি',
                          style: AppText.label,
                        ),
                        StatusChip(
                          r.profit >= 0 ? 'ব্যবসা লাভে আছে' : 'খরচ বেশি হয়েছে',
                          tone: r.profit >= 0 ? Tone.green : Tone.red,
                        ),
                      ],
                    ),
                  ),
                  FittedBox(
                    fit: BoxFit.scaleDown,
                    child: Text(
                      taka(r.profit.abs()),
                      style: AppText.moneyHero.copyWith(
                        fontSize: 34,
                        color: r.profit >= 0
                            ? AppColors.primaryDark
                            : AppColors.red,
                      ),
                    ),
                  ),
                  const Text(
                    'মোট বিক্রি থেকে মাল কেনা ও দোকানের খরচ বাদ দিয়ে',
                    style: AppText.muted,
                  ),
                ],
              ),
            ),
            const SectionHeader('টাকার হিসাব ও লাভের সমীকরণ'),
            AppCard(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
              child: Column(
                children: [
                  InfoRow('মোট বিক্রি (${bn(r.saleCount)}টি)', taka(r.sales)),
                  InfoRow(
                    'বাদ: মাল কেনা',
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
                    r.profit >= 0 ? 'আনুমানিক লাভ' : 'আনুমানিক ক্ষতি',
                    taka(r.profit, signed: true),
                    bold: true,
                    valueColor: r.profit >= 0
                        ? AppColors.primaryDark
                        : AppColors.red,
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
            if (r.sales > 0 && r.profit >= 0) ...[
              const SectionHeader('বিক্রির টাকা কোথায় গেল?'),
              AppCard(child: _SplitBar(report: r)),
            ],
            if (r.quickCount > 0) ...[
              const SizedBox(height: 12),
              ToneBanner(
                tone: Tone.grey,
                icon: Icons.info_outline,
                text:
                    '${bn(r.quickCount)}টি বিক্রি (${taka(r.quickSales)}) মালের তালিকা ছাড়া লেখা। এগুলো মোট বিক্রিতে আছে, কিন্তু কোন মাল কত বিক্রি হলো সেই হিসাবে নেই।',
              ),
            ],
            if (r.top.isNotEmpty) ...[
              const SectionHeader(
                'সবচেয়ে বেশি বিক্রি হওয়া মাল',
                icon: Icons.emoji_events_outlined,
              ),
              RowGroup(
                children: [
                  for (var i = 0; i < r.top.length; i++)
                    Padding(
                      padding: const EdgeInsets.symmetric(
                        horizontal: 14,
                        vertical: 12,
                      ),
                      child: Row(
                        children: [
                          Avatar(bn(i + 1), tone: Tone.amber, size: 36),
                          const SizedBox(width: 12),
                          Expanded(
                            child: Column(
                              crossAxisAlignment: CrossAxisAlignment.start,
                              children: [
                                Text(
                                  r.top[i].name,
                                  style: const TextStyle(
                                    fontSize: 15,
                                    fontWeight: FontWeight.w600,
                                  ),
                                ),
                                Text(
                                  'মোট বিক্রি: ${qty(r.top[i].qty)} ${r.top[i].unit}',
                                  style: AppText.muted,
                                ),
                              ],
                            ),
                          ),
                          const SizedBox(width: 8),
                          Trailing(
                            children: [
                              Figure(
                                taka(r.top[i].amount),
                                style: AppText.money,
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
          const SectionHeader('এখন যা করা দরকার'),
          RowGroup(
            children: [
              MenuRow(
                icon: Icons.inventory_2_outlined,
                tone: low.isEmpty ? Tone.green : Tone.amber,
                title: low.isEmpty
                    ? 'সব মালের স্টক ঠিক আছে'
                    : '${bn(low.length)}টি মাল কমে গেছে বা শেষ',
                subtitle: low.isEmpty
                    ? null
                    : low.take(3).map((p) => p.name).join(', '),
                onTap: () => context.go('/stock'),
              ),
              MenuRow(
                icon: Icons.people_outline,
                tone: Tone.amber,
                title: 'কাস্টমারের কাছে পাব ${taka(d.totalCustomerDue)}',
                subtitle: '${bn(d.customersWithDue)} জনের বাকি আছে',
                onTap: () => context.push('/reminders'),
              ),
              MenuRow(
                icon: Icons.local_shipping_outlined,
                tone: Tone.red,
                title: 'পাইকারকে দিতে হবে ${taka(d.totalSupplierDue)}',
                subtitle: '${bn(d.suppliersWithDue)} জন পাইকার',
                onTap: () => context.go('/suppliers'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

class _SplitBar extends StatelessWidget {
  const _SplitBar({required this.report});
  final Report report;

  @override
  Widget build(BuildContext context) {
    final r = report;
    final parts = [
      ('মাল কেনা', r.purchases, AppColors.blue),
      ('খরচ', r.expenses, AppColors.amber),
      ('লাভ', r.profit, AppColors.primary),
    ];
    final total = parts.fold(0.0, (s, p) => s + p.$2);
    int pct(double v) => total > 0 ? (v / total * 100).round() : 0;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        ClipRRect(
          borderRadius: BorderRadius.circular(8),
          child: SizedBox(
            height: 18,
            child: Row(
              children: [
                for (final (_, value, color) in parts)
                  if (value > 0)
                    Expanded(
                      flex: (value / total * 1000).round().clamp(1, 1000),
                      child: ColoredBox(color: color),
                    ),
              ],
            ),
          ),
        ),
        const SizedBox(height: 10),
        Wrap(
          spacing: 16,
          runSpacing: 6,
          children: [
            for (final (label, value, color) in parts)
              Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Container(
                    width: 12,
                    height: 12,
                    decoration: BoxDecoration(
                      color: color,
                      borderRadius: BorderRadius.circular(3),
                    ),
                  ),
                  const SizedBox(width: 6),
                  Text(
                    '$label ${bn(pct(value))}%',
                    style: const TextStyle(fontWeight: FontWeight.w600),
                  ),
                ],
              ),
          ],
        ),
      ],
    );
  }
}
