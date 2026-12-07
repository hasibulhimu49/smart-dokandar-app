import '../../core/launch.dart';
import '../../core/support.dart';
import '../../core/ui.dart';

/// The "আরও" tab: shop card and links to everything not on the tab bar.
class MoreScreen extends ConsumerWidget {
  const MoreScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final d = ref.watch(ledgerProvider);
    final shop = d.shop;
    final today = d.txnsOn(DateTime.now());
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
          AppCard(
            onTap: owner ? () => context.push('/settings/shop') : null,
            child: Column(
              children: [
                Row(
                  children: [
                    Avatar(shop?.name ?? '', size: 52),
                    const SizedBox(width: 12),
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(
                            shop?.name ?? '',
                            style: const TextStyle(
                              fontSize: 19,
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            [
                              shop?.owner ?? '',
                              if ((shop?.phone ?? '').isNotEmpty)
                                prettyPhone(shop!.phone),
                            ].join(' • '),
                            style: AppText.muted,
                          ),
                        ],
                      ),
                    ),
                    if (owner)
                      const Icon(Icons.edit_outlined, color: AppColors.muted),
                  ],
                ),
                const Divider(height: 24),
                Row(
                  children: [
                    Expanded(
                      child: _Mini('আজকের বেচা', taka(today.salesTotal)),
                    ),
                    if (access.can(Permission.reports))
                      Expanded(
                        child: _Mini(
                          'মোট বাকি পাওনা',
                          taka(d.totalCustomerDue),
                        ),
                      ),
                  ],
                ),
              ],
            ),
          ),
          group('টাকা-পয়সা ও ব্যবসার হিসাব', [
            if (access.can(Permission.reports))
              MenuRow(
                icon: Icons.account_balance_wallet_outlined,
                title: 'টাকা-পয়সা',
                subtitle: 'ক্যাশ বাক্স, পাওনা ও দেনা',
                trailing: Text(taka(d.cashInHand), style: AppText.money),
                onTap: () => context.push('/money'),
              ),
            MenuRow(
              icon: Icons.receipt_long_outlined,
              tone: Tone.red,
              title: 'দোকানের খরচ',
              subtitle: 'চা-নাস্তা, বিদ্যুৎ বিল ও দোকান ভাড়া',
              onTap: () => context.push('/expenses'),
            ),
            if (access.can(Permission.reports))
              MenuRow(
                icon: Icons.bar_chart,
                tone: Tone.blue,
                title: 'ব্যবসার রিপোর্ট',
                subtitle: 'লাভ-ক্ষতি ও সেরা মালের তালিকা',
                onTap: () => context.push('/report'),
              ),
            MenuRow(
              icon: Icons.list_alt,
              title: 'সব লেনদেন',
              subtitle: 'সকল বেচাকেনার ইতিহাস ও খতিয়ান',
              onTap: () => context.push('/transactions'),
            ),
          ]),
          group('দোকান পরিচালনা', [
            MenuRow(
              icon: Icons.send_outlined,
              tone: Tone.amber,
              title: 'বাকি মনে করানো',
              subtitle: 'কাস্টমারকে এসএমএস বা হোয়াটসঅ্যাপে তাগাদা',
              trailing: d.customersWithDue > 0
                  ? StatusChip('${bn(d.customersWithDue)} জন', tone: Tone.amber)
                  : null,
              onTap: () => context.push('/reminders'),
            ),
            if (owner)
              MenuRow(
                icon: Icons.badge_outlined,
                tone: Tone.blue,
                title: 'কর্মচারী',
                subtitle: 'কে কী কাজ করতে পারবে',
                trailing: d.staff.isEmpty
                    ? null
                    : StatusChip('${bn(d.staff.length)} জন', tone: Tone.blue),
                onTap: () => context.push('/staff'),
              ),
          ]),
          group('সেটিংস ও নিরাপত্তা', [
            if (owner)
              MenuRow(
                icon: Icons.storefront_outlined,
                title: 'দোকানের তথ্য',
                subtitle: 'নাম, ঠিকানা ও দোকানের ধরন',
                onTap: () => context.push('/settings/shop'),
              ),
            if (owner)
              MenuRow(
                icon: Icons.print_outlined,
                title: 'রশিদের সেটিংস',
                subtitle: 'রশিদে কী কী লেখা থাকবে',
                onTap: () => context.push('/settings/receipt'),
              ),
            if (owner)
              MenuRow(
                icon: Icons.lock_outline,
                title: 'নিরাপত্তা ও পিন',
                subtitle: d.settings.pin == null
                    ? 'পিন দেওয়া নেই'
                    : 'পিন চালু আছে',
                onTap: () => context.push('/settings/security'),
              ),
            if (owner)
              MenuRow(
                icon: Icons.sd_storage_outlined,
                title: 'ডাটা ও ব্যাকআপ',
                subtitle: 'হিসাব কোথায় সেভ আছে',
                onTap: () => context.push('/settings/backup'),
              ),
            MenuRow(
              icon: Icons.help_outline,
              tone: Tone.blue,
              title: 'সাহায্য',
              subtitle: 'কীভাবে হিসাব রাখবেন',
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
              subtitle: 'আপনার তথ্য কোথায় থাকে',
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

class _Mini extends StatelessWidget {
  const _Mini(this.label, this.value);
  final String label;
  final String value;

  @override
  Widget build(BuildContext context) {
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(label, style: AppText.muted),
        Text(value, style: AppText.money.copyWith(fontSize: 18)),
      ],
    );
  }
}
