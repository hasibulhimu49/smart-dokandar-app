import '../../core/launch.dart';
import '../../core/ui.dart';
import '../sales/quick_sale_sheet.dart';
import 'party_form_sheet.dart';
import 'party_kind.dart';
import 'reminder.dart';

/// One customer's or supplier's account: balance, actions and history.
class PartyLedgerScreen extends ConsumerStatefulWidget {
  const PartyLedgerScreen({super.key, required this.kind, required this.id});
  final PartyKind kind;
  final String id;

  @override
  ConsumerState<PartyLedgerScreen> createState() => _PartyLedgerScreenState();
}

class _PartyLedgerScreenState extends ConsumerState<PartyLedgerScreen> {
  bool _thisMonth = false;

  Future<void> _delete(Party p) async {
    final kind = widget.kind;
    final yes = await confirmDialog(
      context,
      title: '${p.name}-কে মুছবেন?',
      message:
          'খাতা থেকে এই ${kind.noun} বাদ যাবে। পুরনো লেনদেনগুলো থেকে যাবে।',
      confirmLabel: 'মুছে ফেলুন',
      destructive: true,
    );
    if (!yes || !mounted) return;
    final ledger = ref.read(ledgerProvider.notifier);
    final ok = await guard(
      context,
      () => kind.isCustomer
          ? ledger.removeCustomer(p.id)
          : ledger.removeSupplier(p.id),
      success: '${p.name} মুছে ফেলা হয়েছে',
    );
    if (ok && mounted) context.pop();
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    // Selling covers a customer's khata; buying covers a supplier's.
    final canAct = access.can(
      widget.kind.isCustomer ? Permission.sell : Permission.buy,
    );
    final canDelete = access.can(Permission.delete);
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
    final all = d.txnsOf(p.id);
    final now = DateTime.now();
    final shown = _thisMonth
        ? all
              .where(
                (t) => t.date.year == now.year && t.date.month == now.month,
              )
              .toList()
        : all;
    final billed = all.fold(
      0.0,
      (s, t) =>
          s +
          switch (t.type) {
            TxnType.sale ||
            TxnType.purchase ||
            TxnType.customerOpening ||
            TxnType.supplierOpening => t.total,
            _ => 0,
          },
    );
    final settled = billed - due;

    return Scaffold(
      appBar: AppBar(
        title: Text(kind.isCustomer ? 'কাস্টমার খাতা' : 'পাইকার খাতা'),
        actions: [
          if (p.phone.isNotEmpty)
            IconButton(
              tooltip: 'ফোন করুন',
              onPressed: () => callPhone(context, p.phone),
              icon: const Icon(Icons.call_outlined),
            ),
          if (canAct || canDelete)
            PopupMenuButton<String>(
              onSelected: (v) {
                if (v == 'edit') showPartyForm(context, kind, existing: p);
                if (v == 'delete') _delete(p);
              },
              itemBuilder: (_) => [
                if (canAct)
                  const PopupMenuItem(value: 'edit', child: Text('তথ্য বদলান')),
                if (canDelete)
                  const PopupMenuItem(
                    value: 'delete',
                    child: Text('মুছে ফেলুন'),
                  ),
              ],
            ),
        ],
      ),
      body: PageList(
        children: [
          AppCard(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Row(
                  children: [
                    Avatar(p.name, tone: kind.tone, size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            p.name,
                            style: const TextStyle(
                              fontSize: 20,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            [
                              p.phone.isEmpty
                                  ? 'মোবাইল নম্বর নেই'
                                  : prettyPhone(p.phone),
                              if (p.address.isNotEmpty) p.address,
                            ].join(' • '),
                            style: AppText.muted,
                          ),
                        ],
                      ),
                    ),
                  ],
                ),
                const Divider(height: 28),
                Text(
                  kind.isCustomer
                      ? 'বর্তমান মোট বাকি'
                      : 'পাইকারকে মোট দিতে হবে',
                  style: AppText.label,
                ),
                Row(
                  children: [
                    Expanded(
                      child: FittedBox(
                        fit: BoxFit.scaleDown,
                        alignment: Alignment.centerLeft,
                        child: Text(
                          taka(due),
                          style: AppText.moneyHero.copyWith(
                            fontSize: 32,
                            color: due > 0
                                ? kind.tone.color
                                : AppColors.primaryDark,
                          ),
                        ),
                      ),
                    ),
                    if (due <= 0)
                      StatusChip(kind.clearLabel, icon: Icons.check),
                  ],
                ),
                if (canAct) ...[
                  const SizedBox(height: 14),
                  Row(
                    children: [
                      Expanded(
                        child: OutlinedButton(
                          onPressed: () => context.push(
                            kind.isCustomer
                                ? '/sale?customer=${p.id}'
                                : '/purchase?supplier=${p.id}',
                          ),
                          child: FittedBox(
                            child: Text(
                              kind.isCustomer ? 'নতুন বিক্রি' : 'মাল কিনেছি',
                            ),
                          ),
                        ),
                      ),
                      const SizedBox(width: 12),
                      Expanded(
                        child: FilledButton(
                          onPressed: due > 0
                              ? () =>
                                    context.push('${kind.base}/${p.id}/payment')
                              : null,
                          child: FittedBox(
                            child: Text(
                              kind.isCustomer ? 'টাকা পেয়েছি' : 'টাকা দিয়েছি',
                            ),
                          ),
                        ),
                      ),
                    ],
                  ),
                  if (kind.isCustomer) ...[
                    const SizedBox(height: 8),
                    SizedBox(
                      width: double.infinity,
                      child: FilledButton.tonalIcon(
                        onPressed: () =>
                            showQuickSaleSheet(context, customer: p),
                        icon: const Icon(Icons.bolt),
                        label: const FittedBox(
                          child: Text('দ্রুত বাকি লিখুন — মাল ছাড়া'),
                        ),
                      ),
                    ),
                  ],
                ],
              ],
            ),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow('মোট কেনাকাটা', taka(billed)),
                InfoRow(
                  kind.isCustomer ? 'জমা দিয়েছেন' : 'পরিশোধ করেছি',
                  taka(settled),
                  valueColor: AppColors.primaryDark,
                ),
                InfoRow(
                  kind.isCustomer ? 'বাকি আছে' : 'দিতে হবে',
                  taka(due),
                  valueColor: due > 0 ? kind.tone.color : null,
                ),
              ],
            ),
          ),
          if (kind.isCustomer && due > 0) ...[
            const SizedBox(height: 12),
            OutlinedButton.icon(
              onPressed: () => showReminderSheet(
                context,
                shopName: d.shop?.name ?? '',
                customer: p,
                due: due,
              ),
              icon: const Icon(Icons.send_outlined),
              label: const Text('বাকির তাগাদা পাঠান'),
            ),
          ],
          const SizedBox(height: 8),
          SectionHeader(
            'লেনদেনের হিসাব',
            trailing: ChoiceChips<bool>(
              options: const [(false, 'সব'), (true, 'এই মাস')],
              selected: _thisMonth,
              onSelected: (v) => setState(() => _thisMonth = v),
            ),
          ),
          if (shown.isEmpty)
            const AppCard(
              child: EmptyState(
                icon: Icons.receipt_long_outlined,
                title: 'কোনো লেনদেন নেই',
              ),
            )
          else
            RowGroup(
              children: [for (final t in shown) TxnRow(t, showDate: true)],
            ),
        ],
      ),
    );
  }
}
