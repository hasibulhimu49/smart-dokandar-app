import '../../core/ui.dart';

/// Adds stock that arrived outside a recorded purchase.
Future<void> showAddStockSheet(BuildContext context, Product product) {
  return showAppSheet<void>(
    context,
    title: 'নতুন স্টক তুলুন',
    subtitle: '${product.name} • এখন আছে ${qty(product.stock)} ${product.unit}',
    builder: (_) => _StockForm(product: product, adjust: false),
  );
}

/// Corrects stock for damage, loss or a counting difference.
Future<void> showAdjustStockSheet(BuildContext context, Product product) {
  return showAppSheet<void>(
    context,
    title: 'স্টক সমন্বয়',
    subtitle: 'নষ্ট, ঘাটতি বা গোনায় পার্থক্য হলে মিলিয়ে নিন',
    builder: (_) => _StockForm(product: product, adjust: true),
  );
}

class _StockForm extends ConsumerStatefulWidget {
  const _StockForm({required this.product, required this.adjust});
  final Product product;
  final bool adjust;

  @override
  ConsumerState<_StockForm> createState() => _StockFormState();
}

class _StockFormState extends ConsumerState<_StockForm> with SubmitOnce {
  final _form = GlobalKey<FormState>();
  final _qty = TextEditingController();
  final _note = TextEditingController();
  bool _reduce = true;

  @override
  void dispose() {
    _qty.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() => once(_submit);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final p = widget.product;
    final amount = parseNum(_qty.text)!;
    final delta = widget.adjust && _reduce ? -amount : amount;
    final ok = await guard(
      context,
      () => ref
          .read(ledgerProvider.notifier)
          .moveStock(
            p.id,
            delta,
            widget.adjust ? MoveReason.adjust : MoveReason.add,
            _note.text,
          ),
      success: 'স্টক আপডেট হয়েছে',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final p = widget.product;
    final reducing = widget.adjust && _reduce;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (widget.adjust)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: SegmentedButton<bool>(
                segments: const [
                  ButtonSegment(
                    value: true,
                    label: Text('কমাতে হবে'),
                    icon: Icon(Icons.remove),
                  ),
                  ButtonSegment(
                    value: false,
                    label: Text('বাড়াতে হবে'),
                    icon: Icon(Icons.add),
                  ),
                ],
                selected: {_reduce},
                onSelectionChanged: (s) => setState(() => _reduce = s.first),
              ),
            ),
          Labeled(
            'পরিমাণ (${p.unit})',
            required: true,
            child: TextFormField(
              controller: _qty,
              autofocus: true,
              keyboardType: const TextInputType.numberWithOptions(
                decimal: true,
              ),
              inputFormatters: numberInput,
              style: const TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
              decoration: InputDecoration(hintText: '০', suffixText: p.unit),
              validator: (v) {
                final e = amountValidator(v);
                if (e != null) return e;
                if (reducing && parseNum(v)! > p.stock) {
                  return 'দোকানে আছে মাত্র ${qty(p.stock)} ${p.unit}';
                }
                return null;
              },
            ),
          ),
          if (!widget.adjust)
            Padding(
              padding: const EdgeInsets.only(bottom: 16),
              child: Wrap(
                spacing: 8,
                children: [
                  for (final q in const [5, 10, 25, 50])
                    ActionChip(
                      label: Text('+${bn(q)} ${p.unit}'),
                      onPressed: () {
                        final now = parseNum(_qty.text) ?? 0;
                        _qty.text = fieldNum(now + q);
                      },
                    ),
                ],
              ),
            ),
          Labeled(
            widget.adjust ? 'কারণ' : 'মন্তব্য বা চালান নম্বর',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(
              controller: _note,
              decoration: InputDecoration(
                hintText: widget.adjust
                    ? 'যেমন: নষ্ট হয়ে গেছে'
                    : 'যেমন: চালান #৪৫১',
              ),
            ),
          ),
          if (!widget.adjust)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: Text(
                'ডিলারের কাছ থেকে কেনা পণ্য হলে "পণ্য কিনি" থেকে লিখুন, তাহলে টাকা ও দেনার হিসাবও মিলবে।',
                style: AppText.muted,
              ),
            ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('নিশ্চিত করুন'),
          ),
        ],
      ),
    );
  }
}

/// Lets the user choose a product, or create one on the spot.
Future<Product?> pickProduct(BuildContext context, LedgerData d) {
  return showPickerSheet<Product>(
    context,
    title: 'পণ্য বেছে নিন',
    searchHint: 'পণ্য খুঁজুন (চাল, ডাল, তেল...)',
    items: d.products,
    nameOf: (p) => p.name,
    subtitleOf: (p) => '${taka(p.salePrice)} / ${p.unit}',
    trailingOf: (p) => StatusChip(
      p.status == StockStatus.out ? 'স্টক শেষ' : '${qty(p.stock)} ${p.unit}',
      tone: p.status.tone,
    ),
    createLabel: 'নতুন পণ্য যোগ করুন',
    onCreate: (ctx) => ctx.push<Product>('/stock/new'),
    emptyMessage: 'কোনো পণ্য পাওয়া যায়নি',
  );
}
