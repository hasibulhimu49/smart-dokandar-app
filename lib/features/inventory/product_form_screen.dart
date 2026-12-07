import '../../core/ui.dart';
import '../parties/party_form_sheet.dart';
import '../parties/party_kind.dart';

/// Creates a product or edits its name, prices and alert level.
/// Pops with the saved [Product].
class ProductFormScreen extends ConsumerStatefulWidget {
  const ProductFormScreen({super.key, this.id});
  final String? id;

  @override
  ConsumerState<ProductFormScreen> createState() => _ProductFormScreenState();
}

class _ProductFormScreenState extends ConsumerState<ProductFormScreen>
    with SubmitOnce {
  final _form = GlobalKey<FormState>();
  late final Product? _existing = ref.read(ledgerProvider).product(widget.id);
  late final _name = TextEditingController(text: _existing?.name);
  late final _sale = TextEditingController(text: _num(_existing?.salePrice));
  late final _buy = TextEditingController(text: _num(_existing?.buyPrice));
  late final _alert = TextEditingController(text: _num(_existing?.alertLevel));
  final _stock = TextEditingController();
  late String _unit = _existing?.unit ?? productUnits.first;
  late String? _supplierId = _existing?.supplierId;

  static String _num(double? v) => v == null || v == 0 ? '' : fieldNum(v);

  @override
  void dispose() {
    for (final c in [_name, _sale, _buy, _alert, _stock]) {
      c.dispose();
    }
    super.dispose();
  }

  Future<void> _pickSupplier() async {
    final d = ref.read(ledgerProvider);
    final s = await showPickerSheet<Party>(
      context,
      title: 'পাইকার বেছে নিন',
      searchHint: 'পাইকার খুঁজুন',
      items: d.suppliers,
      nameOf: (p) => p.name,
      subtitleOf: (p) => p.phone.isEmpty ? p.address : prettyPhone(p.phone),
      createLabel: 'নতুন পাইকার',
      onCreate: (ctx) => showPartyForm(ctx, PartyKind.supplier),
      emptyMessage: 'কোনো পাইকার নেই',
    );
    if (s != null) setState(() => _supplierId = s.id);
  }

  Future<void> _save() => once(_submit);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final product = Product(
      id: _existing?.id ?? newId(),
      name: _name.text.trim(),
      unit: _unit,
      salePrice: parseNum(_sale.text) ?? 0,
      buyPrice: parseNum(_buy.text) ?? 0,
      alertLevel: parseNum(_alert.text) ?? 0,
      stock: _existing?.stock ?? (parseNum(_stock.text) ?? 0),
      supplierId: _supplierId,
    );
    final ok = await guard(
      context,
      () => ref.read(ledgerProvider.notifier).saveProduct(product),
      success: _existing == null ? 'নতুন মাল যোগ হয়েছে' : 'তথ্য সেভ হয়েছে',
    );
    if (ok && mounted) context.pop(product);
  }

  @override
  Widget build(BuildContext context) {
    final supplier = ref.watch(ledgerProvider).supplier(_supplierId);
    Widget number(
      TextEditingController c, {
      String? prefix,
      String? suffix,
      bool optional = false,
    }) => TextFormField(
      controller: c,
      keyboardType: const TextInputType.numberWithOptions(decimal: true),
      inputFormatters: numberInput,
      textInputAction: TextInputAction.next,
      validator: (v) =>
          amountValidator(v, optional: optional, allowZero: optional),
      decoration: InputDecoration(
        hintText: '০',
        prefixText: prefix,
        suffixText: suffix,
      ),
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          _existing == null ? 'নতুন মাল যোগ করুন' : 'মালের তথ্য বদলান',
        ),
      ),
      body: Form(
        key: _form,
        child: PageList(
          children: [
            Labeled(
              'মালের নাম',
              required: true,
              child: TextFormField(
                controller: _name,
                autofocus: _existing == null,
                textInputAction: TextInputAction.next,
                validator: (v) => requiredText(v, message: 'মালের নাম লিখুন'),
                decoration: const InputDecoration(
                  hintText: 'যেমন: চাল (মিনিকেট)',
                ),
              ),
            ),
            Labeled(
              'কীসে মাপেন?',
              required: true,
              child: ChoiceChips<String>(
                wrap: true,
                options: [for (final u in productUnits) (u, u)],
                selected: _unit,
                onSelected: (v) => setState(() => _unit = v),
              ),
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Expanded(
                  child: Labeled(
                    'বিক্রির দাম',
                    required: true,
                    child: number(_sale, prefix: '৳ '),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: Labeled(
                    'কেনার দাম',
                    child: number(_buy, prefix: '৳ ', optional: true),
                  ),
                ),
              ],
            ),
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                if (_existing == null) ...[
                  Expanded(
                    child: Labeled(
                      'এখন দোকানে আছে',
                      child: number(_stock, suffix: _unit, optional: true),
                    ),
                  ),
                  const SizedBox(width: 12),
                ],
                Expanded(
                  child: Labeled(
                    'সতর্কতা মাত্রা',
                    child: number(_alert, suffix: _unit, optional: true),
                  ),
                ),
              ],
            ),
            const Padding(
              padding: EdgeInsets.only(bottom: 16),
              child: Text(
                'স্টক সতর্কতা মাত্রায় বা তার নিচে নামলে "কমতি" সংকেত দেখাবে।',
                style: AppText.muted,
              ),
            ),
            Labeled(
              'প্রধান পাইকার',
              hint: '(ঐচ্ছিক)',
              child: RowGroup(
                children: [
                  MenuRow(
                    icon: Icons.local_shipping_outlined,
                    tone: Tone.blue,
                    title: supplier?.name ?? 'পাইকার বেছে নিন',
                    onTap: _pickSupplier,
                    trailing: supplier == null
                        ? null
                        : IconButton(
                            tooltip: 'বাদ দিন',
                            onPressed: () => setState(() => _supplierId = null),
                            icon: const Icon(Icons.close),
                          ),
                  ),
                ],
              ),
            ),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          onPressed: busy ? null : _save,
          child: const Text('সংরক্ষণ করুন'),
        ),
      ),
    );
  }
}
