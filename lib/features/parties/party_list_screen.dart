import '../../core/ui.dart';
import 'party_form_sheet.dart';
import 'party_kind.dart';

enum _Filter { all, due }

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
      if (q.isEmpty) return true;
      return p.name.toLowerCase().contains(q) ||
          p.phone.contains(en(q).replaceAll('-', ''));
    }).toList();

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
                      : 'ডিলার যোগ করে পণ্য কেনা ও দেনার হিসাব রাখুন।',
                  actionLabel: canAdd ? kind.addLabel : null,
                  onAction: canAdd ? _add : null,
                ),
              ),
            )
          : PageList(
              children: [
                ChoiceChips<_Filter>(
                  segmented: true,
                  options: [
                    (_Filter.all, 'সব (${bn(all.length)})'),
                    (_Filter.due, '${kind.dueFilter} (${bn(withDue)})'),
                  ],
                  selected: _filter,
                  onSelected: (v) => setState(() => _filter = v),
                ),
                const SizedBox(height: 12),
                SearchField(
                  hint: kind.searchHint,
                  onChanged: (v) => setState(() => _query = v),
                ),
                const SizedBox(height: 12),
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
                        _PartyRow(kind: kind, party: p, due: due),
                    ],
                  ),
              ],
            ),
    );
  }
}

class _PartyRow extends StatelessWidget {
  const _PartyRow({required this.kind, required this.party, required this.due});

  final PartyKind kind;
  final Party party;
  final double due;

  @override
  Widget build(BuildContext context) {
    final hasDue = due > 0;
    return InkWell(
      onTap: () => context.push('${kind.base}/${party.id}'),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
        child: Row(
          children: [
            IconBadge(
              kind.isCustomer
                  ? Icons.person_outline
                  : Icons.local_shipping_outlined,
              tone: kind.isCustomer ? Tone.green : Tone.blue,
            ),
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
                      fontSize: 17,
                      fontWeight: FontWeight.w700,
                    ),
                  ),
                  if (party.phone.isNotEmpty)
                    Text(
                      prettyPhone(party.phone),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: AppText.muted,
                    ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              maxWidth: 110,
              children: [
                if (hasDue) ...[
                  Figure(
                    kind.dueLabel,
                    style: AppText.muted.copyWith(color: AppColors.amberText),
                  ),
                  Figure(
                    taka(due),
                    style: AppText.money.copyWith(
                      fontSize: 17,
                      color: AppColors.amberText,
                    ),
                  ),
                ] else
                  Figure(kind.clearLabel, style: AppText.muted),
              ],
            ),
            const SizedBox(width: 4),
            const Icon(Icons.chevron_right, color: AppColors.muted),
          ],
        ),
      ),
    );
  }
}
