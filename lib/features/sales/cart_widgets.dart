import '../../core/ui.dart';

/// Edits the quantity and unit price of one cart line.
Future<LineItem?> showLineEditor(
  BuildContext context,
  LineItem item, {
  required String priceLabel,
  double? stock,
}) {
  return showAppSheet<LineItem>(
    context,
    title: item.name,
    subtitle: stock == null ? null : 'দোকানে আছে ${qty(stock)} ${item.unit}',
    builder: (_) => _LineEditor(item: item, priceLabel: priceLabel),
  );
}

class _LineEditor extends StatefulWidget {
  const _LineEditor({required this.item, required this.priceLabel});
  final LineItem item;
  final String priceLabel;

  @override
  State<_LineEditor> createState() => _LineEditorState();
}

class _LineEditorState extends State<_LineEditor> {
  final _form = GlobalKey<FormState>();
  late final _qty = TextEditingController(text: fieldNum(widget.item.qty));
  late final _price = TextEditingController(
    text: widget.item.price > 0 ? fieldNum(widget.item.price) : '',
  );

  @override
  void dispose() {
    _qty.dispose();
    _price.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final total = (parseNum(_qty.text) ?? 0) * (parseNum(_price.text) ?? 0);
    Widget field(TextEditingController c, {String? prefix, String? suffix}) =>
        TextFormField(
          controller: c,
          keyboardType: const TextInputType.numberWithOptions(decimal: true),
          inputFormatters: numberInput,
          onChanged: (_) => setState(() {}),
          validator: amountValidator,
          style: const TextStyle(fontSize: 20, fontWeight: FontWeight.w700),
          decoration: InputDecoration(prefixText: prefix, suffixText: suffix),
        );
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Labeled(
                  'পরিমাণ',
                  child: field(_qty, suffix: widget.item.unit),
                ),
              ),
              const SizedBox(width: 12),
              Expanded(
                child: Labeled(
                  widget.priceLabel,
                  child: field(_price, prefix: '৳ '),
                ),
              ),
            ],
          ),
          InfoRow('মোট', taka(total), bold: true),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: () {
              if (!_form.currentState!.validate()) return;
              Navigator.pop(
                context,
                widget.item.copyWith(
                  qty: parseNum(_qty.text),
                  price: parseNum(_price.text),
                ),
              );
            },
            child: const Text('ঠিক আছে'),
          ),
        ],
      ),
    );
  }
}

/// One line of a sale or purchase cart.
class CartItemCard extends StatelessWidget {
  const CartItemCard({
    super.key,
    required this.item,
    required this.onChanged,
    required this.onRemove,
    required this.onEdit,
    this.warning,
  });

  final LineItem item;
  final ValueChanged<LineItem> onChanged;
  final VoidCallback onRemove;
  final VoidCallback onEdit;
  final String? warning;

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: AppCard(
        padding: const EdgeInsets.fromLTRB(14, 10, 6, 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Expanded(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text(
                        item.name,
                        style: const TextStyle(
                          fontSize: 17,
                          fontWeight: FontWeight.w700,
                        ),
                      ),
                      Text(
                        'প্রতি ${item.unit} ${taka(item.price)}',
                        style: AppText.muted,
                      ),
                    ],
                  ),
                ),
                const SizedBox(width: 8),
                Trailing(
                  children: [
                    Figure(
                      taka(item.total),
                      style: AppText.money.copyWith(
                        fontSize: 18,
                        color: AppColors.primaryDark,
                      ),
                    ),
                  ],
                ),
                IconButton(
                  tooltip: 'বাদ দিন',
                  onPressed: onRemove,
                  icon: const Icon(Icons.close, color: AppColors.muted),
                ),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: [
                TextButton.icon(
                  onPressed: onEdit,
                  icon: const Icon(Icons.edit_outlined, size: 18),
                  label: const Text('বদলান'),
                ),
                const Spacer(),
                QtyStepper(
                  value: item.qty,
                  unit: item.unit,
                  onChanged: (v) => onChanged(item.copyWith(qty: v)),
                  onTapValue: onEdit,
                ),
                const SizedBox(width: 8),
              ],
            ),
            if (warning != null)
              Padding(
                padding: const EdgeInsets.only(top: 8, right: 8),
                child: ToneBanner(text: warning!, icon: Icons.warning_amber),
              ),
          ],
        ),
      ),
    );
  }
}

/// Card that shows the chosen customer/supplier, or invites picking one.
class PartySlot extends StatelessWidget {
  const PartySlot({
    super.key,
    required this.title,
    required this.emptyLabel,
    required this.party,
    required this.onPick,
    this.onClear,
    this.badge,
  });

  final String title;
  final String emptyLabel;
  final Party? party;
  final VoidCallback onPick;
  final VoidCallback? onClear;
  final Widget? badge;

  @override
  Widget build(BuildContext context) {
    final p = party;
    return AppCard(
      padding: const EdgeInsets.fromLTRB(14, 12, 10, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              const Icon(
                Icons.person_outline,
                size: 18,
                color: AppColors.primary,
              ),
              const SizedBox(width: 6),
              Expanded(child: Text(title, style: AppText.label)),
              ?badge,
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Avatar(p?.name ?? '?', tone: p == null ? Tone.grey : Tone.green),
              const SizedBox(width: 12),
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      p?.name ?? emptyLabel,
                      style: const TextStyle(
                        fontSize: 17,
                        fontWeight: FontWeight.w700,
                      ),
                    ),
                    if (p != null && p.phone.isNotEmpty)
                      Text(prettyPhone(p.phone), style: AppText.muted),
                  ],
                ),
              ),
              if (p != null && onClear != null)
                IconButton(
                  tooltip: 'বাদ দিন',
                  onPressed: onClear,
                  icon: const Icon(Icons.close, color: AppColors.muted),
                ),
              FilledButton.tonal(
                style: FilledButton.styleFrom(minimumSize: const Size(48, 48)),
                onPressed: onPick,
                child: Text(p == null ? 'বেছে নিন' : 'বদলান'),
              ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Asks before throwing away a half-filled entry. Returns true to leave.
Future<bool> confirmDiscard(BuildContext context) => confirmDialog(
  context,
  title: 'হিসাবটি বাদ দেবেন?',
  message: 'যা লিখেছেন তা সেভ হয়নি। বের হলে মুছে যাবে।',
  confirmLabel: 'বাদ দিন',
  cancelLabel: 'লিখতে থাকি',
  destructive: true,
);
