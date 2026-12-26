import '../../core/ui.dart';
import '../inventory/stock_sheets.dart';
import '../parties/party_form_sheet.dart';
import '../parties/party_kind.dart';
import 'cart_widgets.dart';

/// New sale: who, what, and how much was paid now.
class SaleScreen extends ConsumerStatefulWidget {
  const SaleScreen({super.key, this.customerId});
  final String? customerId;

  @override
  ConsumerState<SaleScreen> createState() => _SaleScreenState();
}

class _SaleScreenState extends ConsumerState<SaleScreen> {
  final _paid = TextEditingController();
  final _items = <LineItem>[];
  late Party? _customer = ref.read(ledgerProvider).customer(widget.customerId);
  late bool _credit = _customer != null;
  PayMethod _method = PayMethod.cash;
  bool _busy = false;
  bool _saved = false;

  double get _total => _items.fold(0.0, (s, i) => s + i.total);
  double get _paidNow => _credit
      ? (parseNum(_paid.text) ?? 0).clamp(0, _total).toDouble()
      : _total;

  @override
  void dispose() {
    _paid.dispose();
    super.dispose();
  }

  Future<void> _pickCustomer() async {
    final d = ref.read(ledgerProvider);
    final c = await showPickerSheet<Party>(
      context,
      title: 'কার কাছে বিক্রি?',
      searchHint: 'নাম বা মোবাইল দিয়ে খুঁজুন',
      items: d.customers,
      nameOf: (p) => p.name,
      subtitleOf: (p) => p.phone.isEmpty ? p.address : prettyPhone(p.phone),
      trailingOf: (p) {
        final due = d.partyDue(p.id);
        return due > 0
            ? StatusChip('বাকি ${taka(due)}', tone: Tone.amber)
            : const SizedBox.shrink();
      },
      createLabel: 'নতুন কাস্টমার',
      onCreate: (ctx) => showPartyForm(ctx, PartyKind.customer),
      emptyMessage: 'কোনো কাস্টমার নেই',
    );
    if (c != null) setState(() => _customer = c);
  }

  Future<void> _addItem() async {
    final p = await pickProduct(context, ref.read(ledgerProvider));
    if (p == null) return;
    setState(() {
      final i = _items.indexWhere((e) => e.productId == p.id);
      if (i >= 0) {
        _items[i] = _items[i].copyWith(qty: _items[i].qty + 1);
      } else {
        _items.add(
          LineItem(
            productId: p.id,
            name: p.name,
            unit: p.unit,
            qty: 1,
            price: p.salePrice,
          ),
        );
      }
    });
  }

  Future<void> _edit(int index) async {
    final item = _items[index];
    final edited = await showLineEditor(
      context,
      item,
      priceLabel: 'বিক্রির দর',
      stock: ref.read(ledgerProvider).product(item.productId)?.stock,
    );
    if (edited != null) setState(() => _items[index] = edited);
  }

  Future<void> _finish() async {
    if (_items.isEmpty) {
      showSnack(context, 'অন্তত একটি পণ্য যোগ করুন', error: true);
      return;
    }
    final typed = parseNum(_paid.text) ?? 0;
    if (_credit && typed > _total) {
      showSnack(
        context,
        'পাওয়া টাকা মোট বিলের চেয়ে বেশি হতে পারে না',
        error: true,
      );
      return;
    }
    if (_total - _paidNow > 0 && _customer == null) {
      showSnack(context, 'বাকি রাখতে হলে কাস্টমার বেছে নিন', error: true);
      return;
    }
    final d = ref.read(ledgerProvider);
    final short = _items.where((i) {
      final p = d.product(i.productId);
      return p != null && i.qty > p.stock;
    }).toList();
    if (short.isNotEmpty) {
      final yes = await confirmDialog(
        context,
        title: 'স্টকে পণ্য কম আছে',
        message:
            '${short.map((e) => e.name).join(', ')} — খাতার স্টকের চেয়ে বেশি বিক্রি লিখছেন। তবুও বিক্রি শেষ করবেন?',
        confirmLabel: 'হ্যাঁ, বিক্রি করুন',
      );
      if (!yes) return;
    }
    if (!mounted) return;
    setState(() => _busy = true);
    Txn? txn;
    final ok = await guard(context, () async {
      txn = await ref
          .read(ledgerProvider.notifier)
          .addSale(
            customer: _customer,
            items: List.of(_items),
            paid: _paidNow,
            method: _method,
          );
    });
    if (!mounted) return;
    setState(() => _busy = false);
    if (ok && txn != null) {
      _saved = true;
      context.pushReplacement('/transactions/${txn!.id}?done=1');
    }
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final prevDue = _customer == null ? 0.0 : d.partyDue(_customer!.id);
    final total = _total;
    final due = total - _paidNow;

    return PopScope(
      canPop: _items.isEmpty || _saved,
      onPopInvokedWithResult: (didPop, _) async {
        if (didPop) return;
        if (await confirmDiscard(context) && context.mounted) {
          _saved = true;
          Navigator.of(context).pop();
        }
      },
      child: Scaffold(
        appBar: AppBar(
          title: Row(
            children: [
              const Flexible(
                child: Text('পণ্য বিক্রি', overflow: TextOverflow.ellipsis),
              ),
              const SizedBox(width: 8),
              Flexible(
                child: StatusChip('#${bn(d.nextMemo)}', tone: Tone.grey),
              ),
            ],
          ),
        ),
        body: PageList(
          children: [
            SegmentedButton<bool>(
              segments: const [
                ButtonSegment(
                  value: false,
                  label: Text('নগদ বিক্রি'),
                  icon: Icon(Icons.payments_outlined),
                ),
                ButtonSegment(
                  value: true,
                  label: Text('বাকি বিক্রি'),
                  icon: Icon(Icons.schedule),
                ),
              ],
              selected: {_credit},
              onSelectionChanged: (s) => setState(() => _credit = s.first),
            ),
            const SizedBox(height: 12),
            PartySlot(
              title: 'কার কাছে বিক্রি?',
              emptyLabel: 'নগদ কাস্টমার',
              party: _customer,
              onPick: _pickCustomer,
              onClear: () => setState(() => _customer = null),
              badge: prevDue > 0
                  ? StatusChip('আগের বাকি ${taka(prevDue)}', tone: Tone.amber)
                  : null,
            ),
            const SizedBox(height: 8),
            SectionHeader(
              'পণ্যের তালিকা (${bn(_items.length)}টি)',
              icon: Icons.shopping_cart_outlined,
              trailing: FilledButton.icon(
                style: FilledButton.styleFrom(
                  minimumSize: const Size(48, 44),
                  textStyle: const TextStyle(
                    fontFamily: 'HindSiliguri',
                    fontSize: 15,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                onPressed: _addItem,
                icon: const Icon(Icons.add, size: 20),
                label: const Text('পণ্য যোগ করুন'),
              ),
            ),
            if (_items.isEmpty)
              AppCard(
                onTap: _addItem,
                child: const EmptyState(
                  icon: Icons.add_shopping_cart,
                  title: 'এখনও কোনো পণ্য যোগ হয়নি',
                  message: '"পণ্য যোগ করুন" চেপে তালিকা থেকে পণ্য বেছে নিন।',
                ),
              ),
            for (var i = 0; i < _items.length; i++)
              CartItemCard(
                key: ValueKey(_items[i].productId),
                item: _items[i],
                onChanged: (v) => setState(() => _items[i] = v),
                onRemove: () => setState(() => _items.removeAt(i)),
                onEdit: () => _edit(i),
                warning: () {
                  final p = d.product(_items[i].productId);
                  return p != null && _items[i].qty > p.stock
                      ? 'স্টকে আছে মাত্র ${qty(p.stock)} ${p.unit}'
                      : null;
                }(),
              ),
            if (_items.isNotEmpty) ...[
              const SizedBox(height: 4),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InfoRow('মোট পণ্যের বিল', taka(total), bold: true),
                    if (_credit) ...[
                      const Divider(height: 24),
                      const Text('নগদ টাকা পেয়েছি', style: AppText.label),
                      const SizedBox(height: 6),
                      AmountField(
                        controller: _paid,
                        onChanged: (_) => setState(() {}),
                        fullAmount: total,
                        validator: (v) => amountValidator(
                          v,
                          optional: true,
                          allowZero: true,
                          max: total,
                          maxMessage: 'মোট বিলের চেয়ে বেশি হতে পারে না',
                        ),
                      ),
                    ],
                    const SizedBox(height: 12),
                    const Text('টাকা নেওয়ার মাধ্যম', style: AppText.label),
                    const SizedBox(height: 6),
                    ChoiceChips<PayMethod>(
                      wrap: true,
                      options: [for (final m in PayMethod.values) (m, m.label)],
                      selected: _method,
                      onSelected: (m) => setState(() => _method = m),
                    ),
                    if (due > 0) ...[
                      const SizedBox(height: 12),
                      ToneBanner(
                        icon: Icons.error_outline,
                        text: _customer == null
                            ? 'বাকি থাকবে ${taka(due)} — কাস্টমার বেছে নিন'
                            : 'আজকের বাকি ${taka(due)} • মোট বাকি দাঁড়াবে ${taka(prevDue + due)}',
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ],
        ),
        bottomNavigationBar: BottomBar(
          child: FilledButton.icon(
            onPressed: _busy ? null : _finish,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              'বিক্রি শেষ করুন${total > 0 ? ' (${taka(total)})' : ''}',
            ),
          ),
        ),
      ),
    );
  }
}
