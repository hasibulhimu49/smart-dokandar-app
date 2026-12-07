import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../app/theme.dart';
import '../../data/models.dart';
import '../format.dart';
import '../labels.dart';
import 'basics.dart';

/// One ledger entry in a list. Tapping opens its detail screen.
class TxnRow extends StatelessWidget {
  const TxnRow(this.txn, {super.key, this.showDate = false});

  final Txn txn;
  final bool showDate;

  @override
  Widget build(BuildContext context) {
    final t = txn;
    final flow = t.cashFlow;
    final (String figure, Color color) = switch (t.type) {
      TxnType.customerOpening ||
      TxnType.supplierOpening => (taka(t.total), AppColors.amber),
      TxnType.sale => (taka(t.total, signed: true), AppColors.primaryDark),
      TxnType.purchase => (taka(-t.total), AppColors.red),
      _ => (
        taka(flow, signed: true),
        flow >= 0 ? AppColors.primaryDark : AppColors.red,
      ),
    };
    final when = showDate ? bnDateTime(t.date) : bnTime(t.date);
    final hasDue =
        (t.type == TxnType.sale || t.type == TxnType.purchase) && t.due > 0;
    return InkWell(
      onTap: () => context.push('/transactions/${t.id}'),
      child: Padding(
        padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 12),
        child: Row(
          children: [
            IconBadge(t.type.icon, tone: t.type.tone, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    t.title,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: const TextStyle(
                      fontSize: 15,
                      fontWeight: FontWeight.w600,
                    ),
                  ),
                  Text(
                    [when, if (t.summary.isNotEmpty) t.summary].join(' • '),
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: AppText.muted,
                  ),
                ],
              ),
            ),
            const SizedBox(width: 8),
            Trailing(
              children: [
                Figure(figure, style: AppText.money.copyWith(color: color)),
                if (hasDue)
                  StatusChip('বাকি ${taka(t.due)}', tone: Tone.amber)
                else if (t.method != PayMethod.cash && t.paid > 0)
                  Figure(t.method.label, style: AppText.muted),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
