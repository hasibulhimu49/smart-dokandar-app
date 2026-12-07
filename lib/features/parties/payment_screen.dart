import '../../core/launch.dart';
import '../../core/ui.dart';
import 'party_kind.dart';

/// Records money received from a customer or paid to a supplier.
class PaymentScreen extends ConsumerStatefulWidget {
  const PaymentScreen({super.key, required this.kind, required this.id});
  final PartyKind kind;
  final String id;

  @override
  ConsumerState<PaymentScreen> createState() => _PaymentScreenState();
}

class _PaymentScreenState extends ConsumerState<PaymentScreen> {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  PayMethod _method = PayMethod.cash;
  bool _sendSms = false;
  bool _busy = false;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save(Party p, double due) async {
    if (!_form.currentState!.validate()) return;
    final amount = parseNum(_amount.text)!;
    final kind = widget.kind;
    final ledger = ref.read(ledgerProvider.notifier);
    setState(() => _busy = true);
    final ok = await guard(
      context,
      () => kind.isCustomer
          ? ledger.addCustomerPayment(p, amount, _method, _note.text)
          : ledger.addSupplierPayment(p, amount, _method, _note.text),
      success: kind.isCustomer
          ? '${taka(amount)} জমা হয়েছে'
          : '${taka(amount)} পরিশোধ লেখা হয়েছে',
    );
    if (!mounted) return;
    setState(() => _busy = false);
    if (!ok) return;
    if (_sendSms && p.phone.isNotEmpty) {
      final shop = ref.read(ledgerProvider).shop?.name ?? '';
      final left = due - amount;
      final text = kind.isCustomer
          ? 'জনাব ${p.name}, আপনার ${taka(amount)} জমা হয়েছে। বর্তমান বাকি ${taka(left)}। — $shop'
          : '${p.name}, $shop থেকে ${taka(amount)} পরিশোধ করা হয়েছে। বর্তমান পাওনা ${taka(left)}।';
      await openSms(context, p.phone, text);
    }
    if (mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final d = ref.watch(ledgerProvider);
    final p = kind.find(d, widget.id);
    if (p == null) {
      return Scaffold(
        appBar: AppBar(),
        body: Center(
          child: EmptyState(
            icon: Icons.person_off_outlined,
            title: 'এই ${kind.noun} আর খাতায় নেই',
          ),
        ),
      );
    }
    final due = d.partyDue(p.id);
    final entered = (parseNum(_amount.text) ?? 0).clamp(0, due).toDouble();
    final left = due - entered;

    return Scaffold(
      appBar: AppBar(
        title: Text(
          kind.isCustomer
              ? '${p.name}-এর কাছ থেকে টাকা নিয়েছি'
              : '${p.name}-কে টাকা দিয়েছি',
        ),
      ),
      body: Form(
        key: _form,
        child: PageList(
          children: [
            AppCard(
              child: Row(
                children: [
                  _Step(
                    kind.isCustomer ? 'আগের বাকি' : 'আগে দিতে হবে',
                    taka(due),
                    kind.tone.color,
                  ),
                  const Icon(Icons.remove, color: AppColors.muted, size: 18),
                  _Step(
                    kind.isCustomer ? 'জমা নিচ্ছেন' : 'পরিশোধ করছেন',
                    taka(entered),
                    AppColors.primaryDark,
                  ),
                  const Icon(
                    Icons.drag_handle,
                    color: AppColors.muted,
                    size: 18,
                  ),
                  _Step(
                    kind.isCustomer ? 'নতুন বাকি' : 'এখন দিতে হবে',
                    taka(left),
                    left > 0 ? kind.tone.color : AppColors.primaryDark,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 16),
            Labeled(
              kind.isCustomer ? 'কত টাকা নিয়েছেন?' : 'কত টাকা দিয়েছেন?',
              required: true,
              child: AmountField(
                controller: _amount,
                autofocus: true,
                onChanged: (_) => setState(() {}),
                fullAmount: due,
                fullLabel: kind.isCustomer ? 'পুরো বাকি' : 'পুরো দেনা',
                quick: const [1000, 500, 200, 100],
                validator: (v) => amountValidator(
                  v,
                  max: due,
                  maxMessage: kind.isCustomer
                      ? 'মোট বাকি ${taka(due)}-এর বেশি নেওয়া যাবে না'
                      : 'মোট দেনা ${taka(due)}-এর বেশি দেওয়া যাবে না',
                ),
              ),
            ),
            Labeled(
              kind.isCustomer ? 'টাকা কীভাবে পেলেন?' : 'টাকা কীভাবে দিলেন?',
              child: MethodPicker(
                value: _method,
                onChanged: (m) => setState(() => _method = m),
              ),
            ),
            Labeled(
              'নোট',
              hint: '(ঐচ্ছিক)',
              child: TextFormField(
                controller: _note,
                decoration: const InputDecoration(
                  hintText: 'রশিদ নম্বর বা অন্য কোনো তথ্য',
                ),
              ),
            ),
            if (p.phone.isNotEmpty)
              AppCard(
                padding: const EdgeInsets.fromLTRB(14, 4, 6, 4),
                child: Row(
                  children: [
                    const Icon(Icons.sms_outlined, color: AppColors.primary),
                    const SizedBox(width: 10),
                    Expanded(
                      child: Text(
                        'সেভ করার পর ${kind.noun}কে এসএমএস রসিদ পাঠাব',
                        style: const TextStyle(fontWeight: FontWeight.w500),
                      ),
                    ),
                    Switch(
                      value: _sendSms,
                      onChanged: (v) => setState(() => _sendSms = v),
                    ),
                  ],
                ),
              ),
          ],
        ),
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          onPressed: _busy || due <= 0 ? null : () => _save(p, due),
          child: Text(
            '${kind.isCustomer ? 'টাকা নিয়েছি' : 'টাকা দিয়েছি'}${entered > 0 ? ' (${taka(entered)})' : ''}',
          ),
        ),
      ),
    );
  }
}

class _Step extends StatelessWidget {
  const _Step(this.label, this.value, this.color);
  final String label;
  final String value;
  final Color color;

  @override
  Widget build(BuildContext context) {
    return Expanded(
      child: Column(
        children: [
          Text(
            label,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: AppText.muted,
          ),
          FittedBox(
            fit: BoxFit.scaleDown,
            child: Text(
              value,
              style: AppText.money.copyWith(fontSize: 18, color: color),
            ),
          ),
        ],
      ),
    );
  }
}
