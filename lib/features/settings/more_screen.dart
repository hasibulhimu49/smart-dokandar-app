import '../../core/launch.dart';
import '../../core/support.dart';
import '../../core/ui.dart';

/// The "আরও" tab: links to everything not on the tab bar.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final shop = d.shop;
    final access = ref.watch(accessProvider);
    final owner = access.isOwner;
    final hasPin = d.settings.pin != null;

    Widget group(String title, List<Widget> rows) => Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionHeader(title),
        RowGroup(children: rows),
      ],
    );

    return Scaffold(
      appBar: AppBar(titleSpacing: 16, title: const Text('আরও')),
      body: PageList(
        children: [
          if (!owner) ...[
            ToneBanner(
              tone: Tone.blue,
              icon: Icons.badge_outlined,
              text:
                  '${access.staff?.name ?? 'কর্মচারী'} হিসেবে ঢুকেছেন। শুধু অনুমতি দেওয়া কাজগুলো করা যাবে।',
            ),
            const SizedBox(height: 12),
          ],
          RowGroup(
            children: [
              if (owner)
                MenuRow(
                  icon: Icons.person_outline,
                  title: 'আমার প্রোফাইল',
                  subtitle: shop?.name,
                  onTap: () => context.push('/settings/shop'),
                ),
              MenuRow(
                icon: Icons.receipt_long_outlined,
                tone: Tone.amber,
                title: 'দোকানের খরচ',
                onTap: () => context.push('/expenses'),
              ),
              MenuRow(
                icon: Icons.list_alt,
                title: 'সব লেনদেন',
                onTap: () => context.push('/transactions'),
              ),
              if (access.can(Permission.reports))
                MenuRow(
                  icon: Icons.account_balance_wallet_outlined,
                  title: 'ক্যাশের হিসাব',
                  trailing: Text(taka(d.cashInHand), style: AppText.money),
                  onTap: () => context.push('/money'),
                ),
              MenuRow(
                icon: Icons.send_outlined,
                tone: Tone.amber,
                title: 'বাকি মনে করানো',
                trailing: d.customersWithDue > 0
                    ? StatusChip(
                        '${bn(d.customersWithDue)} জন',
                        tone: Tone.amber,
                      )
                    : null,
                onTap: () => context.push('/reminders'),
              ),
              if (owner)
                MenuRow(
                  icon: Icons.badge_outlined,
                  tone: Tone.blue,
                  title: 'কর্মচারী',
                  trailing: d.staff.isEmpty
                      ? null
                      : StatusChip('${bn(d.staff.length)} জন', tone: Tone.blue),
                  onTap: () => context.push('/staff'),
                ),
            ],
          ),
          if (owner)
            group('সেটিংস', [
              MenuRow(
                icon: Icons.print_outlined,
                title: 'রশিদের সেটিংস',
                onTap: () => context.push('/settings/receipt'),
              ),
              MenuRow(
                icon: Icons.lock_outline,
                title: 'নিরাপত্তা ও পিন',
                subtitle: hasPin ? 'পিন চালু আছে' : 'পিন দেওয়া নেই',
                onTap: () => context.push('/settings/security'),
              ),
              MenuRow(
                icon: Icons.sd_storage_outlined,
                title: 'ডাটা ও ব্যাকআপ',
                onTap: () => context.push('/settings/backup'),
              ),
            ]),
          group('সাহায্য', [
            MenuRow(
              icon: Icons.help_outline,
              title: 'সাহায্য',
              onTap: () => context.push('/help'),
            ),
            if (supportPhone != null)
              MenuRow(
                icon: Icons.support_agent,
                title: 'সাপোর্টে ফোন করুন',
                subtitle: prettyPhone(supportPhone!),
                onTap: () => callPhone(context, supportPhone!),
              ),
            MenuRow(
              icon: Icons.privacy_tip_outlined,
              tone: Tone.grey,
              title: 'গোপনীয়তা নীতি',
              onTap: () => context.push('/privacy'),
            ),
            MenuRow(
              icon: Icons.description_outlined,
              tone: Tone.grey,
              title: 'ব্যবহারের শর্ত',
              onTap: () => context.push('/terms'),
            ),
          ]),
          const SizedBox(height: 16),
          if (hasPin) ...[
            FilledButton.tonalIcon(
              onPressed: () => ref.read(sessionProvider.notifier).lock(),
              icon: const Icon(Icons.lock_outline),
              label: const Text('অ্যাপ লক করুন'),
            ),
            const SizedBox(height: 10),
          ],
          if (owner)
            OutlinedButton.icon(
              style: OutlinedButton.styleFrom(
                foregroundColor: AppColors.red,
                side: const BorderSide(color: AppColors.redBorder),
              ),
              onPressed: () async {
                final yes = await confirmDialog(
                  context,
                  title: 'লগআউট করবেন?',
                  message: 'আপনার হিসাব এই ফোনে সেভ থাকবে। আবার ঢুকতে মোবাইল নম্বর ও কোড লাগবে।',
                  confirmLabel: 'লগআউট',
                  destructive: true,
                );
                if (yes) await ref.read(sessionProvider.notifier).signOut();
              },
              icon: const Icon(Icons.logout),
              label: const Text('লগআউট করুন'),
            ),
          const SizedBox(height: 12),
          const Center(
            child: Text(
              'স্মার্ট দোকানদার • স্মার্ট হিসাব, সফল ব্যবসা',
              style: AppText.muted,
            ),
          ),
        ],
      ),
    );
  }
}
