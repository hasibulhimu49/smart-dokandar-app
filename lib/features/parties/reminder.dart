import '../../core/launch.dart';
import '../../core/ui.dart';
import '../home/alerts.dart' show overdueDays;

String reminderText(String shopName, Party customer, double due) =>
    'আসসালামু আলাইকুম ${customer.name}, $shopName-এ আপনার ${taka(due)} বাকি আছে। '
    'সুবিধামতো পরিশোধ করার জন্য অনুরোধ করছি। ধন্যবাদ।';

/// Lets the shopkeeper review a reminder and hand it to SMS or WhatsApp.
Future<void> showReminderSheet(
  BuildContext context, {
  required String shopName,
  required Party customer,
  required double due,
}) {
  return showAppSheet<void>(
    context,
    title: 'বাকি মনে করানো',
    subtitle: '${customer.name} • বাকি ${taka(due)}',
    builder: (_) => _ReminderBody(
      customer: customer,
      initialText: reminderText(shopName, customer, due),
    ),
  );
}

class _ReminderBody extends StatefulWidget {
  const _ReminderBody({required this.customer, required this.initialText});
  final Party customer;
  final String initialText;

  @override
  State<_ReminderBody> createState() => _ReminderBodyState();
}

class _ReminderBodyState extends State<_ReminderBody> {
  late final _text = TextEditingController(text: widget.initialText);

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final phone = widget.customer.phone;
    final hasPhone = phone.isNotEmpty;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        Labeled(
          'বার্তা',
          hint: '(চাইলে বদলাতে পারেন)',
          child: TextField(controller: _text, minLines: 3, maxLines: 6),
        ),
        if (!hasPhone) ...[
          const ToneBanner(
            text: 'এই কাস্টমারের মোবাইল নম্বর খাতায় নেই। বার্তাটি কপি করে নিজে পাঠাতে পারেন, অথবা আগে নম্বর যোগ করুন।',
          ),
          const SizedBox(height: 12),
        ],
        if (hasPhone) ...[
          FilledButton.icon(
            onPressed: () => openSms(context, phone, _text.text),
            icon: const Icon(Icons.sms_outlined),
            label: const Text('এসএমএস অ্যাপে খুলুন'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: () => openWhatsApp(context, phone, _text.text),
            icon: const Icon(Icons.chat_outlined),
            label: const Text('হোয়াটসঅ্যাপে খুলুন'),
          ),
          const SizedBox(height: 10),
        ],
        OutlinedButton.icon(
          onPressed: () => copyText(context, _text.text),
          icon: const Icon(Icons.copy),
          label: const Text('বার্তা কপি করুন'),
        ),
        const SizedBox(height: 8),
        const Text(
          'বার্তাটি আপনার ফোনের নিজস্ব অ্যাপ থেকে যাবে; পাঠানোর আগে আপনি দেখে নিতে পারবেন।',
          style: AppText.muted,
        ),
      ],
    );
  }
}

/// Everyone who owes money, longest-waiting first.
class RemindersScreen extends ConsumerWidget {
  const RemindersScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final now = DateTime.now();
    final rows = <(Party, double, int)>[];
    for (final c in d.customers) {
      final due = d.partyDue(c.id);
      if (due <= 0) continue;
      final since = d.dueSince(c.id) ?? now;
      rows.add((c, due, dayStart(now).difference(dayStart(since)).inDays));
    }
    rows.sort((a, b) => b.$3.compareTo(a.$3));
    return Scaffold(
      appBar: AppBar(title: const Text('বাকি মনে করানো')),
      body: rows.isEmpty
          ? const Center(
              child: EmptyState(
                icon: Icons.sentiment_satisfied_alt,
                title: 'কারও কাছে বাকি নেই',
                message: 'কাস্টমারের বাকি হলে এখান থেকে তাগাদা দিতে পারবেন।',
              ),
            )
          : PageList(
              children: [
                if (ref.watch(accessProvider).can(Permission.reports))
                  MetricCard(
                    label: 'মোট বাকি পাওনা',
                    value: taka(d.totalCustomerDue),
                    tone: Tone.amber,
                    tinted: true,
                    note: '${bn(rows.length)} জন কাস্টমারের কাছে',
                  ),
                const SizedBox(height: 12),
                RowGroup(
                  children: [
                    for (final (c, due, days) in rows)
                      Padding(
                        padding: const EdgeInsets.fromLTRB(14, 10, 10, 10),
                        child: Row(
                          children: [
                            Avatar(c.name, tone: Tone.amber, size: 40),
                            const SizedBox(width: 12),
                            Expanded(
                              child: Column(
                                crossAxisAlignment: CrossAxisAlignment.start,
                                children: [
                                  Text(
                                    c.name,
                                    style: const TextStyle(
                                      fontSize: 16,
                                      fontWeight: FontWeight.w600,
                                    ),
                                  ),
                                  Text(
                                    '${taka(due)} • ${days == 0 ? 'আজকের বাকি' : '${bn(days)} দিন ধরে বাকি'}',
                                    style: TextStyle(
                                      fontSize: 13,
                                      color: days >= overdueDays
                                          ? AppColors.red
                                          : AppColors.muted,
                                    ),
                                  ),
                                ],
                              ),
                            ),
                            FilledButton.tonalIcon(
                              style: FilledButton.styleFrom(
                                minimumSize: const Size(48, 48),
                              ),
                              onPressed: () => showReminderSheet(
                                context,
                                shopName: d.shop?.name ?? '',
                                customer: c,
                                due: due,
                              ),
                              icon: const Icon(Icons.send, size: 18),
                              label: const Text('তাগাদা'),
                            ),
                          ],
                        ),
                      ),
                  ],
                ),
              ],
            ),
    );
  }
}
