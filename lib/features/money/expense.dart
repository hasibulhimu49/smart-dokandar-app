import '../../core/ui.dart';

/// Records a shop expense such as rent, electricity or tea.
Future<void> showExpenseSheet(BuildContext context, {String? category}) {
  return showAppSheet<void>(
    context,
    title: 'দোকানের খরচ লিখুন',
    builder: (_) => _ExpenseForm(category: category),
  );
}

class _ExpenseForm extends ConsumerStatefulWidget {
  const _ExpenseForm({this.category});
  final String? category;

  @override
  ConsumerState<_ExpenseForm> createState() => _ExpenseFormState();
}

class _ExpenseFormState extends ConsumerState<_ExpenseForm> with SubmitOnce {
  final _form = GlobalKey<FormState>();
  final _amount = TextEditingController();
  final _note = TextEditingController();
  late String _category = widget.category ?? expenseCategories.first;
  PayMethod _method = PayMethod.cash;

  @override
  void dispose() {
    _amount.dispose();
    _note.dispose();
    super.dispose();
  }

  Future<void> _save() => once(_submit);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final ok = await guard(
      context,
      () => ref
          .read(ledgerProvider.notifier)
          .addExpense(_category, parseNum(_amount.text)!, _method, _note.text),
      success: 'খরচ খাতায় লেখা হয়েছে',
    );
    if (ok && mounted) Navigator.pop(context);
  }

  @override
  Widget build(BuildContext context) {
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Labeled(
            'কীসের খরচ?',
            child: ChoiceChips<String>(
              wrap: true,
              options: [for (final c in expenseCategories) (c, c)],
              selected: _category,
              onSelected: (v) => setState(() => _category = v),
            ),
          ),
          Labeled(
            'কত টাকা?',
            required: true,
            child: AmountField(
              controller: _amount,
              autofocus: true,
              quick: const [50, 100, 500, 1000],
              validator: amountValidator,
            ),
          ),
          Labeled(
            'কীভাবে দিলেন?',
            child: ChoiceChips<PayMethod>(
              wrap: true,
              options: [for (final m in PayMethod.values) (m, m.label)],
              selected: _method,
              onSelected: (m) => setState(() => _method = m),
            ),
          ),
          Labeled(
            'নোট',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(controller: _note),
          ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('খরচ সেভ করুন'),
          ),
        ],
      ),
    );
  }
}

class ExpensesScreen extends ConsumerWidget {
  const ExpensesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canAdd = access.can(Permission.expense);
    final now = DateTime.now();
    final all = d.txns.where((t) => t.type == TxnType.expense).toList();
    final month = all.where(
      (t) => t.date.year == now.year && t.date.month == now.month,
    );
    final today = all.where((t) => sameDay(t.date, now));
    final byCategory = <String, double>{};
    for (final t in month) {
      final c = t.category ?? 'অন্যান্য';
      byCategory[c] = (byCategory[c] ?? 0) + t.total;
    }
    final categories = byCategory.entries.toList()
      ..sort((a, b) => b.value.compareTo(a.value));

    return Scaffold(
      appBar: AppBar(title: const Text('দোকানের খরচ')),
      floatingActionButton: !canAdd
          ? null
          : FloatingActionButton.extended(
              onPressed: () => showExpenseSheet(context),
              icon: const Icon(Icons.add),
              label: const Text('খরচ লিখুন'),
            ),
      body: all.isEmpty
          ? Center(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'এখনও কোনো খরচ লেখা হয়নি',
                message:
                    'ভাড়া, বিদ্যুৎ বিল, চা-নাস্তা — সব খরচ এখানে লিখে রাখুন।',
                actionLabel: canAdd ? 'খরচ লিখুন' : null,
                onAction: canAdd ? () => showExpenseSheet(context) : null,
              ),
            )
          : PageList(
              bottomSpace: 96,
              children: [
                IntrinsicHeight(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.stretch,
                    children: [
                      Expanded(
                        child: MetricCard(
                          label: 'আজকের খরচ',
                          value: taka(today.expenseTotal),
                          tone: Tone.red,
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: MetricCard(
                          label: 'এই মাসের খরচ',
                          value: taka(month.expenseTotal),
                          tone: Tone.red,
                        ),
                      ),
                    ],
                  ),
                ),
                if (categories.isNotEmpty) ...[
                  const SectionHeader('এই মাসে কোন খাতে কত'),
                  AppCard(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 16,
                      vertical: 8,
                    ),
                    child: Column(
                      children: [
                        for (final e in categories)
                          InfoRow(e.key, taka(e.value)),
                      ],
                    ),
                  ),
                ],
                const SectionHeader('সব খরচ'),
                RowGroup(
                  children: [for (final t in all) TxnRow(t, showDate: true)],
                ),
              ],
            ),
    );
  }
}
