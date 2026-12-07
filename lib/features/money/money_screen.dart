import '../../core/ui.dart';
import 'expense.dart';

/// Cash position: what is in the drawer, owed to us and owed by us.
class MoneyScreen extends ConsumerWidget {
  const MoneyScreen({super.key});

  Future<void> _reconcile(BuildContext context, double current) {
    return showAppSheet<void>(
      context,
      title: 'ক্যাশ মিলান',
      subtitle: 'খাতা অনুযায়ী আছে ${taka(current)}',
      builder: (_) => const _ReconcileForm(),
    );
  }

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canExpense = access.can(Permission.expense);
    final now = DateTime.now();
    final today = d.txnsOn(now);
    final moneyIn = today.moneyIn;
    final moneyOut = today.moneyOut;
    final net = moneyIn - moneyOut;
    final cash = d.cashInHand;

    return Scaffold(
      appBar: AppBar(title: const Text('টাকা-পয়সার হিসাব')),
      body: PageList(
        children: [
          Text('আজকের পরিস্থিতি • ${bnDate(now)}', style: AppText.muted),
          const SizedBox(height: 8),
          AppCard(
            color: AppColors.greenBg,
            borderColor: AppColors.greenBorder,
            child: Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      const Text(
                        'হাতে নগদ টাকা (ক্যাশ বাক্স)',
                        style: AppText.label,
                      ),
                      FittedBox(
                        fit: BoxFit.scaleDown,
                        child: Text(
                          taka(cash),
                          style: AppText.moneyHero.copyWith(
                            fontSize: 32,
                            color: cash < 0
                                ? AppColors.red
                                : AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ],
                  ),
                ),
                OutlinedButton(
                  style: OutlinedButton.styleFrom(
                    minimumSize: const Size(48, 48),
                  ),
                  onPressed: () => _reconcile(context, cash),
                  child: const Text('মিলান'),
                ),
              ],
            ),
          ),
          if (cash < 0) ...[
            const SizedBox(height: 8),
            const ToneBanner(
              tone: Tone.red,
              text: 'খাতায় ক্যাশ ঋণাত্মক দেখাচ্ছে। ক্যাশ বাক্স গুনে "মিলান" চাপুন।',
            ),
          ],
          const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                Expanded(
                  child: MetricCard(
                    label: 'কাস্টমারের কাছে পাব',
                    value: taka(d.totalCustomerDue),
                    tone: Tone.amber,
                    note: '${bn(d.customersWithDue)} জন কাস্টমার',
                    onTap: () => context.go('/customers'),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: MetricCard(
                    label: 'পাইকারকে দিতে হবে',
                    value: taka(d.totalSupplierDue),
                    tone: Tone.red,
                    note: '${bn(d.suppliersWithDue)} জন পাইকার',
                    onTap: () => context.go('/suppliers'),
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow(
                  'হাতে নগদ ও পাওনা মিলিয়ে',
                  taka(cash + d.totalCustomerDue),
                ),
                InfoRow(
                  'পাইকারের দেনা বাদ দিয়ে প্রকৃত অবস্থা',
                  taka(cash + d.totalCustomerDue - d.totalSupplierDue),
                  bold: true,
                ),
              ],
            ),
          ),
          const SectionHeader('আজকের টাকার চলাচল', icon: Icons.swap_vert),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow(
                  'আজ টাকা এসেছে',
                  taka(moneyIn, signed: true),
                  valueColor: AppColors.primaryDark,
                ),
                InfoRow(
                  'আজ টাকা গেছে',
                  taka(-moneyOut),
                  valueColor: AppColors.red,
                ),
                const Divider(height: 16),
                InfoRow(
                  'আজকের নীট জমা',
                  taka(net, signed: true),
                  bold: true,
                  valueColor: net >= 0 ? AppColors.primaryDark : AppColors.red,
                ),
              ],
            ),
          ),
          const SectionHeader('দোকানের খরচ', icon: Icons.receipt_long_outlined),
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                InfoRow('আজ মোট খরচ', taka(today.expenseTotal)),
                const SizedBox(height: 8),
                if (canExpense)
                  Wrap(
                    spacing: 8,
                    runSpacing: 4,
                    children: [
                      for (final c in expenseCategories.take(4))
                        ActionChip(
                          label: Text(c),
                          onPressed: () =>
                              showExpenseSheet(context, category: c),
                        ),
                    ],
                  ),
                const SizedBox(height: 10),
                Row(
                  children: [
                    if (canExpense) ...[
                      Expanded(
                        child: FilledButton.icon(
                          onPressed: () => showExpenseSheet(context),
                          icon: const Icon(Icons.add),
                          label: const FittedBox(child: Text('খরচ লিখুন')),
                        ),
                      ),
                      const SizedBox(width: 12),
                    ],
                    Expanded(
                      child: OutlinedButton(
                        onPressed: () => context.push('/expenses'),
                        child: const FittedBox(child: Text('সব খরচ')),
                      ),
                    ),
                  ],
                ),
              ],
            ),
          ),
          SectionHeader(
            'সর্বশেষ লেনদেন',
            trailing: TextButton(
              onPressed: () => context.push('/transactions'),
              child: const Text('সব দেখুন'),
            ),
          ),
          if (today.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'আজ এখনও কোনো লেনদেন হয়নি',
              ),
            )
          else
            RowGroup(children: [for (final t in today.take(5)) TxnRow(t)]),
        ],
      ),
    );
  }
}

class _ReconcileForm extends ConsumerStatefulWidget {
  const _ReconcileForm();

  @override
  ConsumerState<_ReconcileForm> createState() => _ReconcileFormState();
}

class _ReconcileFormState extends ConsumerState<_ReconcileForm>
    with SubmitOnce {
  final _form = GlobalKey<FormState>();
  final _counted = TextEditingController();

  @override
  void dispose() {
    _counted.dispose();
    super.dispose();
  }

  Future<void> _save() => once(() async {
    if (!_form.currentState!.validate()) return;
    await ref
        .read(ledgerProvider.notifier)
        .reconcileCash(parseNum(_counted.text)!);
    if (mounted) {
      showSnack(context, 'ক্যাশ মিলানো হয়েছে');
      Navigator.pop(context);
    }
  });

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Labeled(
            'ক্যাশ বাক্সে গুনে কত পেলেন?',
            required: true,
            child: AmountField(
              controller: _counted,
              autofocus: true,
              validator: (v) => amountValidator(v, allowZero: true),
            ),
          ),
          const Text(
            'গোনা টাকার সাথে মিলিয়ে খাতার ক্যাশ ঠিক করা হবে। লেনদেনের তালিকা বদলাবে না।',
            style: AppText.muted,
          ),
          const SizedBox(height: 14),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('মিলিয়ে নিন'),
          ),
        ],
      ),
    );
  }
}
