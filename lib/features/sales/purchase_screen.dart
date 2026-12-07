import '../../core/ui.dart';
import '../inventory/stock_sheets.dart';
import '../parties/party_form_sheet.dart';
import '../parties/party_kind.dart';
import 'cart_widgets.dart';

/// Goods bought from a supplier: raises stock and, if unpaid, supplier debt.
class PurchaseScreen extends ConsumerStatefulWidget {
  const PurchaseScreen({super.key, this.supplierId});
  final String? supplierId;

  @override
  ConsumerState<PurchaseScreen> createState() => _PurchaseScreenState();
}

class _PurchaseScreenState extends ConsumerState<PurchaseScreen> {
  final _paid = TextEditingController();
  final _note = TextEditingController();
  final _items = <LineItem>[];
  late Party? _supplier = ref.read(ledgerProvider).supplier(widget.supplierId);
  PayMethod _method = PayMethod.cash;
  bool _busy = false;
  bool _saved = false;

  double get _total => _items.fold(0.0, (s, i) => s + i.total);

  @override
  void dispose() {
    _paid.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickSupplier() async {
    final d = ref.read(ledgerProvider);
    final s = await showPickerSheet<Party>(
      context,
      title: 'কার কাছ থেকে কিনছেন?',
      searchHint: 'পাইকার খুঁজুন',
      items: d.suppliers,
      nameOf: (p) => p.name,
      subtitleOf: (p) => p.phone.isEmpty ? p.address : prettyPhone(p.phone),
      trailingOf: (p) {
        final due = d.partyDue(p.id);
        return due > 0
            ? StatusChip('দেনা ${taka(due)}', tone: Tone.red)
            : const SizedBox.shrink();
      },
      createLabel: 'নতুন পাইকার',
      onCreate: (ctx) => showPartyForm(ctx, PartyKind.supplier),
      emptyMessage: 'কোনো পাইকার নেই',
    );
    if (s != null) setState(() => _supplier = s);
  }

  Future<void> _addItem() async {
    final p = await pickProduct(context, ref.read(ledgerProvider));
    if (p == null || !mounted) return;
    final index = _items.indexWhere((e) => e.productId == p.id);
    if (index >= 0) return _edit(index);
    final line = await showLineEditor(
      context,
      LineItem(
        productId: p.id,
        name: p.name,
        unit: p.unit,
        qty: 1,
        price: p.buyPrice,
      ),
      priceLabel: 'কেনার দর',
      stock: p.stock,
    );
    if (line != null) setState(() => _items.add(line));
  }

  Future<void> _edit(int index) async {
    final item = _items[index];
    final edited = await showLineEditor(
      context,
      item,
      priceLabel: 'কেনার দর',
      stock: ref.read(ledgerProvider).product(item.productId)?.stock,
    );
    if (edited != null) setState(() => _items[index] = edited);
  }

  Future<void> _save() async {
    if (_supplier == null) {
      showSnack(context, 'পাইকার বেছে নিন', error: true);
      return;
    }
    if (_items.isEmpty) {
      showSnack(context, 'অন্তত একটি মাল যোগ করুন', error: true);
      return;
    }
    final paid = parseNum(_paid.text) ?? 0;
    if (paid > _total) {
      showSnack(
        context,
        'দেওয়া টাকা চালানের মূল্যের চেয়ে বেশি হতে পারে না',
        error: true,
      );
      return;
    }
    setState(() => _busy = true);
    Txn? txn;
    final ok = await guard(context, () async {
      txn = await ref
          .read(ledgerProvider.notifier)
          .addPurchase(
            supplier: _supplier!,
            items: List.of(_items),
            paid: paid,
            method: _method,
            note: _note.text,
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
    final prevDue = _supplier == null ? 0.0 : d.partyDue(_supplier!.id);
    final total = _total;
    final paid = (parseNum(_paid.text) ?? 0).clamp(0, total).toDouble();
    final due = total - paid;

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
        appBar: AppBar(title: const Text('মাল কিনি')),
        body: PageList(
          children: [
            PartySlot(
              title: 'পাইকার / মহাজন',
              emptyLabel: 'পাইকার বেছে নিন',
              party: _supplier,
              onPick: _pickSupplier,
              badge: prevDue > 0
                  ? StatusChip('আগের দেনা ${taka(prevDue)}', tone: Tone.red)
                  : null,
            ),
            const SizedBox(height: 8),
            SectionHeader(
              'মালের বিবরণ (${bn(_items.length)}টি)',
              icon: Icons.inventory_2_outlined,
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
                label: const Text('মাল যোগ করুন'),
              ),
            ),
            if (_items.isEmpty)
              AppCard(
                onTap: _addItem,
                child: const EmptyState(
                  icon: Icons.local_shipping_outlined,
                  title: 'চালানের মাল যোগ করুন',
                  message: 'কোন মাল কত পরিমাণ ও কী দরে কিনলেন তা লিখুন।',
                ),
              ),
            for (var i = 0; i < _items.length; i++)
              CartItemCard(
                key: ValueKey(_items[i].productId),
                item: _items[i],
                onChanged: (v) => setState(() => _items[i] = v),
                onRemove: () => setState(() => _items.removeAt(i)),
                onEdit: () => _edit(i),
              ),
            if (_items.isNotEmpty) ...[
              const SizedBox(height: 4),
              AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    InfoRow('মোট চালানের মূল্য', taka(total), bold: true),
                    const Divider(height: 24),
                    const Text('এখন টাকা দিয়েছি', style: AppText.label),
                    const SizedBox(height: 6),
                    AmountField(
                      controller: _paid,
                      onChanged: (_) => setState(() {}),
                      fullAmount: total,
                      fullLabel: 'পুরো পরিশোধ',
                      validator: (v) => amountValidator(
                        v,
                        optional: true,
                        allowZero: true,
                        max: total,
                        maxMessage: 'চালানের মূল্যের চেয়ে বেশি হতে পারে না',
                      ),
                    ),
                    const SizedBox(height: 12),
                    const Text('টাকা দেওয়ার মাধ্যম', style: AppText.label),
                    const SizedBox(height: 6),
                    ChoiceChips<PayMethod>(
                      wrap: true,
                      options: [for (final m in PayMethod.values) (m, m.label)],
                      selected: _method,
                      onSelected: (m) => setState(() => _method = m),
                    ),
                    const SizedBox(height: 12),
                    TextField(
                      controller: _note,
                      decoration: const InputDecoration(
                        hintText: 'চালান নম্বর বা নোট (ঐচ্ছিক)',
                      ),
                    ),
                    if (due > 0) ...[
                      const SizedBox(height: 12),
                      ToneBanner(
                        tone: Tone.red,
                        icon: Icons.error_outline,
                        text:
                            'দেনা যুক্ত হবে ${taka(due)} • মোট দেনা দাঁড়াবে ${taka(prevDue + due)}',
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
            onPressed: _busy ? null : _save,
            icon: const Icon(Icons.check_circle_outline),
            label: Text(
              'চালান সংরক্ষণ করুন${total > 0 ? ' (${taka(total)})' : ''}',
            ),
          ),
        ),
      ),
    );
  }
}
