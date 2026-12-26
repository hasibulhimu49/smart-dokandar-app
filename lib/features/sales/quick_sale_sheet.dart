import '../../core/ui.dart';
import '../parties/party_form_sheet.dart';
import '../parties/party_kind.dart';
import 'cart_widgets.dart';

/// How much of a quick sale was paid on the spot.
enum _Paid { all, none, part }

/// Writes a sale by its amount alone, without choosing goods: a customer's
/// credit ("Rahim took 200") or cash sales in one line. Stock is not touched.
///
/// With [customer] given the sheet is for that person and starts as credit.
Future<void> showQuickSaleSheet(BuildContext context, {Party? customer}) {
  return showAppSheet<void>(
    context,
    title: 'দ্রুত হিসাব লিখুন',
    subtitle: 'পণ্য না বেছে শুধু টাকার অঙ্ক। স্টক বদলাবে না।',
    builder: (_) => _QuickSaleForm(customer: customer),
  );
}

class _QuickSaleForm extends ConsumerStatefulWidget {
  const _QuickSaleForm({this.customer});
  final Party? customer;

  @override
  ConsumerState<_QuickSaleForm> createState() => _QuickSaleFormState();
}

class _QuickSaleFormState extends ConsumerState<_QuickSaleForm>
    with SubmitOnce {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _received = TextEditingController();
  final _note = TextEditingController();
  late Party? _customer = widget.customer;
  late _Paid _paid = widget.customer == null ? _Paid.all : _Paid.none;

  @override
  void dispose() {
    _amount.dispose();
    _received.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _pickCustomer() async {
    final d = ref.read(ledgerProvider);
    final c = await showPickerSheet<Party>(
      context,
      title: 'কার হিসাব?',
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

  Future<void> _save() => once(_submit);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final amount = parseNum(_amount.text)!;
    final paid = switch (_paid) {
      _Paid.all => amount,
      _Paid.none => 0.0,
      _Paid.part => parseNum(_received.text) ?? 0,
    };
    if (amount - paid > 0 && _customer == null) {
      showSnack(context, 'বাকি রাখতে হলে কাস্টমার বেছে নিন', error: true);
      return;
    }
    final due = amount - paid;
    final ok = await guard(
      context,
      () => ref
          .read(ledgerProvider.notifier)
          .addQuickSale(
            customer: _customer,
            amount: amount,
            paid: paid,
            note: _note.text,
          ),
      success: due > 0
          ? '${_customer!.name}-এর খাতায় ${taka(due)} বাকি লেখা হয়েছে'
          : '${taka(amount)} বিক্রি খাতায় লেখা হয়েছে',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    final fixed = widget.customer != null;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (fixed)
            ToneBanner(
              tone: Tone.green,
              icon: Icons.person_outline,
              text: '${_customer!.name}-এর খাতায় লেখা হবে',
            )
          else
            PartySlot(
              title: 'কার হিসাব?',
              emptyLabel: 'নগদ কাস্টমার',
              party: _customer,
              onPick: _pickCustomer,
              onClear: () => setState(() {
                _customer = null;
                _paid = _Paid.all;
              }),
            ),
          const SizedBox(height: 12),
          Labeled(
            'কত টাকার পণ্য?',
            required: true,
            child: AmountField(
              controller: _amount,
              autofocus: true,
              quick: const [50, 100, 200, 500],
              validator: amountValidator,
            ),
          ),
          Labeled(
            'টাকা পেয়েছেন?',
            child: ChoiceChips<_Paid>(
              wrap: true,
              options: const [
                (_Paid.all, 'পুরো টাকা পেয়েছি'),
                (_Paid.none, 'পুরোটাই বাকি'),
                (_Paid.part, 'কিছু পেয়েছি'),
              ],
              selected: _paid,
              onSelected: (v) => setState(() => _paid = v),
            ),
          ),
          if (_paid == _Paid.part)
            Labeled(
              'কত পেলেন?',
              required: true,
              child: AmountField(
                controller: _received,
                validator: (v) {
                  final bad = amountValidator(v);
                  if (bad != null) return bad;
                  final total = parseNum(_amount.text);
                  if (total != null && parseNum(v!)! > total) {
                    return 'মোট টাকার চেয়ে বেশি হতে পারে না';
                  }
                  return null;
                },
              ),
            ),
          if (_paid != _Paid.all && _customer == null)
            const Padding(
              padding: EdgeInsets.only(bottom: 12),
              child: ToneBanner(
                icon: Icons.person_add_alt,
                text: 'বাকি লিখতে উপরে কাস্টমার বেছে নিন।',
              ),
            ),
          Labeled(
            'নোট',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(
              controller: _note,
              maxLength: 80,
              decoration: const InputDecoration(
                hintText: 'যেমন: চাল-ডাল, সারাদিনের নগদ বিক্রি',
                counterText: '',
              ),
            ),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('খাতায় লিখুন'),
          ),
        ],
      ),
    );
  }
}
