import '../../core/ui.dart';

enum TxnKind { all, sale, purchase, received, paid, expense }

enum Period { today, yesterday, week, month, all }

extension TxnKindX on TxnKind {
  String get label => switch (this) {
    TxnKind.all => 'সব লেনদেন',
    TxnKind.sale => 'পণ্য বিক্রি',
    TxnKind.purchase => 'পণ্য কেনা',
    TxnKind.received => 'টাকা নেওয়া',
    TxnKind.paid => 'টাকা দেওয়া',
    TxnKind.expense => 'দোকানের খরচ',
  };

  bool matches(TxnType t) => switch (this) {
    TxnKind.all => true,
    TxnKind.sale => t == TxnType.sale,
    TxnKind.purchase => t == TxnType.purchase,
    TxnKind.received =>
      t == TxnType.customerPayment || t == TxnType.customerOpening,
    TxnKind.paid =>
      t == TxnType.supplierPayment || t == TxnType.supplierOpening,
    TxnKind.expense => t == TxnType.expense,
  };
}

extension PeriodX on Period {
  String get label => switch (this) {
    Period.today => 'আজ',
    Period.yesterday => 'গতকাল',
    Period.week => 'গত ৭ দিন',
    Period.month => 'এই মাস',
    Period.all => 'সব সময়',
  };

  /// Start (inclusive) and end (exclusive); null means unbounded.
  (DateTime?, DateTime?) range(DateTime now) {
    final today = dayStart(now);
    final tomorrow = today.add(const Duration(days: 1));
    return switch (this) {
      Period.today => (today, tomorrow),
      Period.yesterday => (today.subtract(const Duration(days: 1)), today),
      Period.week => (today.subtract(const Duration(days: 6)), tomorrow),
      Period.month => (DateTime(now.year, now.month), tomorrow),
      Period.all => (null, null),
    };
  }
}

class TxnFilter {
  const TxnFilter({
    this.kind = TxnKind.all,
    this.period = Period.today,
    this.method,
    this.query = '',
  });

  final TxnKind kind;
  final Period period;

  /// Null means any payment method.
  final PayMethod? method;
  final String query;

  /// How many of the sheet's filters differ from the defaults.
  int get activeCount =>
      (kind != TxnKind.all ? 1 : 0) +
      (period != Period.today ? 1 : 0) +
      (method != null ? 1 : 0);

  TxnFilter copyWith({
    TxnKind? kind,
    Period? period,
    PayMethod? method,
    bool anyMethod = false,
    String? query,
  }) => TxnFilter(
    kind: kind ?? this.kind,
    period: period ?? this.period,
    method: anyMethod ? null : (method ?? this.method),
    query: query ?? this.query,
  );

  List<Txn> apply(List<Txn> txns, {DateTime? now}) {
    final (from, to) = period.range(now ?? DateTime.now());
    final q = query.trim().toLowerCase();
    return txns.where((t) {
      if (!kind.matches(t.type)) return false;
      if (method != null && t.method != method) return false;
      if (from != null && t.date.isBefore(from)) return false;
      if (to != null && !t.date.isBefore(to)) return false;
      if (q.isEmpty) return true;
      return t.title.toLowerCase().contains(q) ||
          t.summary.toLowerCase().contains(q) ||
          t.note.toLowerCase().contains(q) ||
          (t.memoNo != null &&
              '${t.memoNo}'.contains(en(q).replaceAll('#', '')));
    }).toList();
  }
}

class TxnFilterNotifier extends Notifier<TxnFilter> {
  @override
  TxnFilter build() => const TxnFilter();
  void set(TxnFilter f) => state = f;
}

final txnFilterProvider =
    NotifierProvider.autoDispose<TxnFilterNotifier, TxnFilter>(
      TxnFilterNotifier.new,
    );

/// Filter sheet: entry type, period and payment method.
Future<TxnFilter?> showFilterSheet(
  BuildContext context,
  TxnFilter current,
  List<Txn> txns,
) {
  return showAppSheet<TxnFilter>(
    context,
    title: 'ফিল্টার করুন',
    subtitle: 'পছন্দমতো হিসাব আলাদা করুন',
    builder: (_) => _FilterForm(current: current, txns: txns),
  );
}

class _FilterForm extends StatefulWidget {
  const _FilterForm({required this.current, required this.txns});
  final TxnFilter current;
  final List<Txn> txns;

  @override
  State<_FilterForm> createState() => _FilterFormState();
}

class _FilterFormState extends State<_FilterForm> {
  late TxnFilter _f = widget.current;

  @override
  Widget build(BuildContext context) {
    final count = _f.apply(widget.txns).length;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const Text('লেনদেনের ধরন', style: AppText.label),
        const SizedBox(height: 8),
        for (final k in TxnKind.values)
          OptionTile(
            title: k.label,
            selected: _f.kind == k,
            onTap: () => setState(() => _f = _f.copyWith(kind: k)),
          ),
        const SizedBox(height: 8),
        const Text('সময়কাল', style: AppText.label),
        const SizedBox(height: 8),
        ChoiceChips<Period>(
          wrap: true,
          options: [for (final p in Period.values) (p, p.label)],
          selected: _f.period,
          onSelected: (p) => setState(() => _f = _f.copyWith(period: p)),
        ),
        const SizedBox(height: 16),
        const Text('টাকা পরিশোধের মাধ্যম', style: AppText.label),
        const SizedBox(height: 8),
        ChoiceChips<PayMethod?>(
          wrap: true,
          options: [
            (null, 'সব মাধ্যম'),
            for (final m in PayMethod.values) (m, m.label),
          ],
          selected: _f.method,
          onSelected: (m) => setState(
            () => _f = m == null
                ? _f.copyWith(anyMethod: true)
                : _f.copyWith(method: m),
          ),
        ),
        const SizedBox(height: 20),
        FilledButton(
          onPressed: () => Navigator.pop(context, _f),
          child: Text('দেখুন (${bn(count)}টি লেনদেন)'),
        ),
        TextButton(
          onPressed: () =>
              Navigator.pop(context, TxnFilter(query: widget.current.query)),
          child: const Text('ফিল্টার রিসেট করুন'),
        ),
      ],
    );
  }
}
