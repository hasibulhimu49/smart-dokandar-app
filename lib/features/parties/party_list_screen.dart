import '../../core/ui.dart';
import 'party_form_sheet.dart';
import 'party_kind.dart';
import 'reminder.dart';

enum _Filter { all, due, clear }

/// The customer dues tab and the supplier tab.
class PartyListScreen extends ConsumerStatefulWidget {
  const PartyListScreen({super.key, required this.kind});
  final PartyKind kind;

  @override
  ConsumerState<PartyListScreen> createState() => _PartyListScreenState();
}

class _PartyListScreenState extends ConsumerState<PartyListScreen> {
  String _query = '';
  _Filter _filter = _Filter.all;

  Future<void> _add() async {
    final created = await showPartyForm(context, widget.kind);
    if (created != null && mounted) {
      showSnack(context, '${created.name} খাতায় যোগ হয়েছে');
    }
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    final d = ref.watch(ledgerProvider);
    final access = ref.watch(accessProvider);
    final canAdd = access.can(
      widget.kind.isCustomer ? Permission.sell : Permission.buy,
    );
    final dues = d.dues;
    final all = [for (final p in kind.list(d)) (p, dues[p.id] ?? 0.0)]
      ..sort((a, b) => b.$2.compareTo(a.$2));
    final withDue = all.where((e) => e.$2 > 0).length;
    final q = _query.trim().toLowerCase();
    final shown = all.where((e) {
      final (p, due) = e;
      if (_filter == _Filter.due && due <= 0) return false;
      if (_filter == _Filter.clear && due > 0) return false;
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.phone.contains(en(q).replaceAll('-', ''));
    }).toList();
    final total = kind.isCustomer ? d.totalCustomerDue : d.totalSupplierDue;

    return Scaffold(
      appBar: AppBar(
        titleSpacing: 16,
        title: Text(kind.listTitle),
        actions: [
          if (canAdd)
            TextButton.icon(
              onPressed: _add,
              icon: const Icon(Icons.person_add_alt),
              label: Text(kind.addLabel),
            ),
          const SizedBox(width: 8),
        ],
      ),
      body: all.isEmpty
          ? Center(
              child: SingleChildScrollView(
                child: EmptyState(
                  icon: kind.isCustomer
                      ? Icons.people_outline
                      : Icons.local_shipping_outlined,
                  title: 'এখনও কোনো ${kind.noun} নেই',
                  message: kind.isCustomer
                      ? 'কাস্টমারের বাকি রাখা শুরু করলে এখানে হিসাব দেখা যাবে।'
                      : 'পাইকার যোগ করে মাল কেনা ও দেনার হিসাব রাখুন।',
                  actionLabel: canAdd ? kind.addLabel : null,
                  onAction: canAdd ? _add : null,
                ),
              ),
            )
          : PageList(
              children: [
                if (access.can(Permission.reports))
                  MetricCard(
                    label: kind.totalLabel,
                    value: taka(total),
                    tone: kind.tone,
                    tinted: true,
                    note:
                        '${bn(withDue)} জনের ${kind.dueLabel} • মোট ${bn(all.length)} জন',
                  ),
                const SizedBox(height: 12),
                SearchField(
                  hint: kind.searchHint,
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 10),
                ChoiceChips<_Filter>(
                  options: [
                    (_Filter.all, 'সবাই (${bn(all.length)})'),
                    (_Filter.due, '${kind.dueLabel} (${bn(withDue)})'),
                    (
                      _Filter.clear,
                      '${kind.clearLabel} (${bn(all.length - withDue)})',
                    ),
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 10),
                if (shown.isEmpty)
                  EmptyState(
                    icon: Icons.search_off,
                    title: 'কোনো ${kind.noun} পাওয়া যায়নি',
                    message:
                        'সঠিক নাম অথবা মোবাইল নম্বর দিয়ে আবার চেষ্টা করুন।',
                  )
                else
                  RowGroup(
                    children: [
                      for (final (p, due) in shown)
                        _PartyRow(
                          kind: kind,
                          party: p,
                          due: due,
                          last: d.lastTxnDate(p.id),
                          shopName: d.shop?.name ?? '',
                        ),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({
    required this.kind,
    required this.party,
    required this.due,
    required this.last,
    required this.shopName,
  });

  final PartyKind kind;
  final Party party;
  final double due;
  final DateTime? last;
  final String shopName;

  @override
  Widget build(BuildContext context) {
    final hasDue = due > 0;
    return InkWell(
      onTap: () => context.push('${kind.base}/${party.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            Avatar(party.name, tone: hasDue ? kind.tone : Tone.green),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    party.name,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 16,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    [
                      if (party.phone.isNotEmpty) prettyPhone(party.phone),
                      if (last != null) 'শেষ লেনদেন: ${bnDay(last!)}',
                    ].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              maxWidth: 100,
              children: [
                if (hasDue) ...[
                  Figure(
                    taka(due),
                    style: AppText.money.copyWith(color: kind.tone.color),
                  ),
                  Figure(kind.dueLabel, style: AppText.muted),
                ] else
                  StatusChip(kind.clearLabel, icon: Icons.check),
              ],
            ),
            if (kind.isCustomer && hasDue)
              IconButton(
                tooltip: 'তাগাদা পাঠান',
                onPressed: () => showReminderSheet(
                  context,
                  shopName: shopName,
                  customer: party,
                  due: due,
                ),
                icon: const Icon(Icons.send_outlined, color: AppColors.amber),
              )
            else
              const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
