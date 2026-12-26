import 'dart:convert';

import 'package:file_picker/file_picker.dart';
import 'package:flutter/services.dart';

import '../../core/launch.dart';
import '../../core/support.dart';
import '../../core/ui.dart';
import '../../data/backup.dart';
import '../../data/error_log.dart';

class ReceiptSettingsScreen extends ConsumerStatefulWidget {
  const ReceiptSettingsScreen({super.key});

  @override
  ConsumerState<ReceiptSettingsScreen> createState() =>
      _ReceiptSettingsScreenState();
}

class _ReceiptSettingsScreenState extends ConsumerState<ReceiptSettingsScreen> {
  late AppSettings _s = ref.read(ledgerProvider).settings;
  late final _footer = TextEditingController(text: _s.receiptFooter);

  @override
  void dispose() {
    _footer.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final shop = ref.watch(ledgerProvider).shop;
    return Scaffold(
      appBar: AppBar(title: const Text('রশিদের সেটিংস')),
      body: PageList(
        children: [
          RowGroup(
            children: [
              SwitchListTile(
                title: const Text('রশিদে দোকানের ঠিকানা'),
                value: _s.receiptShowAddress,
                onChanged: (v) =>
                    setState(() => _s = _s.copyWith(receiptShowAddress: v)),
              ),
              SwitchListTile(
                title: const Text('রশিদে মোবাইল নম্বর'),
                value: _s.receiptShowPhone,
                onChanged: (v) =>
                    setState(() => _s = _s.copyWith(receiptShowPhone: v)),
              ),
            ],
          ),
          const SizedBox(height: 16),
          Labeled(
            'রশিদের নিচের লেখা',
            child: TextField(
              controller: _footer,
              maxLength: 80,
              onChanged: (_) => setState(() {}),
              decoration: const InputDecoration(
                hintText: 'যেমন: ধন্যবাদ, আবার আসবেন।',
              ),
            ),
          ),
          const SectionHeader('রশিদ দেখতে এমন হবে'),
          AppCard(
            child: Column(
              children: [
                Text(
                  shop?.name ?? '',
                  style: const TextStyle(
                    fontSize: 18,
                    fontWeight: FontWeight.w700,
                  ),
                ),
                if (_s.receiptShowAddress && (shop?.address ?? '').isNotEmpty)
                  Text(shop!.address, style: AppText.muted),
                if (_s.receiptShowPhone && (shop?.phone ?? '').isNotEmpty)
                  Text(prettyPhone(shop!.phone), style: AppText.muted),
                const Divider(height: 24),
                InfoRow('চাল — ${qty(5)} কেজি × ${taka(65)}', taka(325)),
                InfoRow('মোট বিল', taka(325), bold: true),
                if (_footer.text.trim().isNotEmpty) ...[
                  const SizedBox(height: 8),
                  Text(_footer.text.trim(), style: AppText.muted),
                ],
              ],
            ),
          ),
        ],
      ),
      bottomNavigationBar: BottomBar(
        child: FilledButton(
          onPressed: () async {
            await ref
                .read(ledgerProvider.notifier)
                .updateSettings(
                  ref
                      .read(ledgerProvider)
                      .settings
                      .copyWith(
                        receiptShowAddress: _s.receiptShowAddress,
                        receiptShowPhone: _s.receiptShowPhone,
                        receiptFooter: _footer.text.trim(),
                      ),
                );
            if (context.mounted) {
              showSnack(context, 'রশিদের সেটিংস সেভ হয়েছে');
              context.pop();
            }
          },
          child: const Text('সেভ করুন'),
        ),
      ),
    );
  }
}

/// Set, change or remove the 4-digit app PIN.
class SecurityScreen extends ConsumerStatefulWidget {
  const SecurityScreen({super.key});

  @override
  ConsumerState<SecurityScreen> createState() => _SecurityScreenState();
}

class _SecurityScreenState extends ConsumerState<SecurityScreen> {
  final _form = GlobalKey<FormState>();
  final _current = TextEditingController();
  final _pin = TextEditingController();
  final _again = TextEditingController();

  @override
  void dispose() {
    _current.dispose();
    _pin.dispose();
    _again.dispose();
    super.dispose();
  }

  Widget _pinField(
    TextEditingController c,
    FormFieldValidator<String> validator,
  ) => TextFormField(
    controller: c,
    obscureText: true,
    keyboardType: TextInputType.number,
    maxLength: 4,
    inputFormatters: [FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]'))],
    validator: validator,
    style: const TextStyle(fontSize: 22, letterSpacing: 10),
    decoration: const InputDecoration(counterText: '', hintText: '••••'),
  );

  @override
  Widget build(BuildContext context) {
    final settings = ref.watch(ledgerProvider).settings;
    final ledger = ref.read(ledgerProvider.notifier);
    final hasPin = settings.pin != null;
    final staff = ref.watch(ledgerProvider).staff;
    String? checkCurrent(String? v) =>
        pinMatches(settings.pin, en(v ?? '')) ? null : 'বর্তমান পিন সঠিক নয়';
    String? checkNew(String? v) {
      final pin = en(v ?? '');
      if (pin.length != 4) return '৪ সংখ্যার পিন দিন';
      // The PIN decides who is opening the app, so it must be the owner's alone.
      return staff.any((s) => pinMatches(s.pin, pin))
          ? 'এই পিনটি একজন কর্মচারীর, অন্য পিন দিন'
          : null;
    }

    return Scaffold(
      appBar: AppBar(title: const Text('নিরাপত্তা ও পিন')),
      body: Form(
        key: _form,
        child: PageList(
          children: [
            ToneBanner(
              tone: hasPin ? Tone.green : Tone.amber,
              icon: hasPin ? Icons.lock : Icons.lock_open,
              text: hasPin ? 'পিন চালু আছে। অ্যাপ খুললে পিন চাইবে।' : 'পিন দেওয়া নেই। পিন দিলে অন্য কেউ আপনার হিসাব দেখতে পারবে না।',
            ),
            const SizedBox(height: 16),
            if (hasPin)
              Labeled('বর্তমান পিন', child: _pinField(_current, checkCurrent)),
            Labeled(
              hasPin ? 'নতুন পিন' : '৪ সংখ্যার পিন দিন',
              child: _pinField(_pin, checkNew),
            ),
            Labeled(
              'পিনটি আবার লিখুন',
              child: _pinField(
                _again,
                (v) =>
                    en(v ?? '') == en(_pin.text) ? null : 'দুটি পিন মিলছে না',
              ),
            ),
            FilledButton(
              onPressed: () async {
                if (!_form.currentState!.validate()) return;
                await ledger.updateSettings(
                  settings.copyWith(pin: hashPin(en(_pin.text))),
                );
                if (context.mounted) {
                  showSnack(context, 'পিন সেভ হয়েছে');
                  context.pop();
                }
              },
              child: Text(hasPin ? 'পিন বদলান' : 'পিন চালু করুন'),
            ),
            if (hasPin) ...[
              const SizedBox(height: 10),
              OutlinedButton(
                style: OutlinedButton.styleFrom(
                  foregroundColor: AppColors.red,
                  side: const BorderSide(color: AppColors.redBorder),
                ),
                onPressed: () async {
                  if (checkCurrent(_current.text) != null) {
                    showSnack(
                      context,
                      'পিন বন্ধ করতে বর্তমান পিন লিখুন',
                      error: true,
                    );
                    return;
                  }
                  await ledger.updateSettings(
                    settings.copyWith(clearPin: true),
                  );
                  if (context.mounted) {
                    showSnack(context, 'পিন বন্ধ করা হয়েছে');
                    context.pop();
                  }
                },
                child: const Text('পিন বন্ধ করুন'),
              ),
            ],
          ],
        ),
      ),
    );
  }
}

class BackupScreen extends ConsumerStatefulWidget {
  const BackupScreen({super.key});

  @override
  ConsumerState<BackupScreen> createState() => _BackupScreenState();
}

class _BackupScreenState extends ConsumerState<BackupScreen> with SubmitOnce {
  Future<void> _saveFile() async {
    final ledger = ref.read(ledgerProvider.notifier);
    final now = DateTime.now();
    final data = ref.read(ledgerProvider);
    try {
      final saved = await FilePicker.saveFile(
        fileName: backupFileName(now),
        // The file carries its own date, so a restore shows when it was made.
        bytes: utf8.encode(
          encodeBackup(
            data.copyWith(settings: data.settings.copyWith(lastBackup: now)),
            now: now,
          ),
        ),
        mimeType: 'application/json',
        dialogTitle: 'ব্যাকআপ ফাইল কোথায় রাখবেন?',
      );
      if (saved == null || !mounted) return;
      await ledger.updateSettings(
        ref.read(ledgerProvider).settings.copyWith(lastBackup: now),
      );
      if (mounted) showSnack(context, 'ব্যাকআপ ফাইল সেভ হয়েছে');
    } catch (_) {
      if (mounted) {
        showSnack(context, 'ব্যাকআপ ফাইল সেভ করা যায়নি', error: true);
      }
    }
  }

  Future<void> _restoreFile() async {
    final BackupFile backup;
    try {
      final file = await FilePicker.pickFile(
        dialogTitle: 'ব্যাকআপ ফাইল বেছে নিন',
      );
      if (file == null) return;
      backup = decodeBackup(utf8.decode(await file.readAsBytes()));
    } catch (_) {
      if (mounted) {
        showSnack(
          context,
          'এটি স্মার্ট দোকানদারের ব্যাকআপ ফাইল নয়, অথবা ফাইলটি নষ্ট',
          error: true,
        );
      }
      return;
    }
    if (!mounted) return;
    final b = backup.ledger;
    final yes = await confirmDialog(
      context,
      title: 'এই ব্যাকআপ থেকে হিসাব ফেরত আনবেন?',
      message:
          '${b.shop!.name}'
          '${backup.savedAt == null ? '' : ' • ${bnDate(backup.savedAt!)}'}'
          ' • ${bn(b.txns.length)}টি লেনদেন, ${bn(b.products.length)}টি পণ্য।\n\n'
          'ফোনে এখন যে হিসাব আছে তা মুছে গিয়ে ব্যাকআপের হিসাব বসবে। এটি আর ফেরানো যাবে না।',
      confirmLabel: 'ফেরত আনুন',
      destructive: true,
    );
    if (!yes || !mounted) return;
    await guard(
      context,
      () => ref.read(ledgerProvider.notifier).restore(b),
      success: 'ব্যাকআপ থেকে হিসাব ফেরত আনা হয়েছে',
    );
  }

  @override
  Widget build(BuildContext context) {
    final d = ref.watch(ledgerProvider);
    final ledger = ref.read(ledgerProvider.notifier);
    final failed = ref.watch(saveFailedProvider);
    final lastBackup = d.settings.lastBackup;
    final hasSample =
        d.customers.any((c) => c.id.startsWith('sample-')) ||
        d.products.any((p) => p.id.startsWith('sample-'));
    final isEmpty =
        d.txns.isEmpty &&
        d.products.isEmpty &&
        d.customers.isEmpty &&
        d.suppliers.isEmpty;

    return Scaffold(
      appBar: AppBar(title: const Text('ডাটা ও ব্যাকআপ')),
      body: PageList(
        children: [
          ToneBanner(
            tone: failed ? Tone.red : Tone.green,
            icon: failed ? Icons.error_outline : Icons.check_circle_outline,
            text: failed
                ? 'শেষ পরিবর্তনটি ফোনে সেভ করা যায়নি।'
                : 'আপনার সব হিসাব এই ফোনে সেভ আছে।',
            trailing: failed
                ? TextButton(
                    onPressed: ledger.retrySave,
                    child: const Text('আবার চেষ্টা'),
                  )
                : null,
          ),
          const SizedBox(height: 8),
          ToneBanner(
            icon: Icons.cloud_off_outlined,
            text: lastBackup == null
                ? 'অনলাইন ব্যাকআপ এখনো চালু হয়নি। ব্যাকআপ ফাইল সেভ করে গুগল ড্রাইভ বা অন্য কোথাও রাখুন; ফোন হারালে সেই ফাইল থেকে হিসাব ফেরত আনা যাবে।'
                : 'শেষ ব্যাকআপ ফাইল: ${bnDay(lastBackup)}। এর পরের হিসাব ওই ফাইলে নেই, তাই নিয়মিত নতুন ফাইল সেভ করুন।',
          ),
          const SizedBox(height: 12),
          FilledButton.icon(
            onPressed: busy ? null : () => once(_saveFile),
            icon: const Icon(Icons.save_alt),
            label: const Text('ব্যাকআপ ফাইল সেভ করুন'),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            onPressed: busy ? null : () => once(_restoreFile),
            icon: const Icon(Icons.settings_backup_restore),
            label: const Text('ব্যাকআপ ফাইল থেকে ফেরত আনুন'),
          ),
          const SectionHeader('খাতায় যা আছে'),
          AppCard(
            padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
            child: Column(
              children: [
                InfoRow('লেনদেন', '${bn(d.txns.length)}টি'),
                InfoRow('পণ্য', '${bn(d.products.length)}টি'),
                InfoRow('কাস্টমার', '${bn(d.customers.length)} জন'),
                InfoRow('ডিলার', '${bn(d.suppliers.length)} জন'),
              ],
            ),
          ),
          const SizedBox(height: 16),
          OutlinedButton.icon(
            onPressed: hasSample
                ? null
                : () async {
                    await ledger.addSampleData();
                    if (context.mounted) {
                      showSnack(context, 'নমুনা হিসাব যোগ হয়েছে');
                    }
                  },
            icon: const Icon(Icons.science_outlined),
            label: Text(
              hasSample ? 'নমুনা হিসাব যোগ করা আছে' : 'নমুনা হিসাব যোগ করুন',
            ),
          ),
          const SizedBox(height: 10),
          OutlinedButton.icon(
            style: OutlinedButton.styleFrom(
              foregroundColor: AppColors.red,
              side: const BorderSide(color: AppColors.redBorder),
            ),
            onPressed: isEmpty
                ? null
                : () async {
                    final yes = await confirmDialog(
                      context,
                      title: 'সব হিসাব মুছে ফেলবেন?',
                      message: 'সব লেনদেন, পণ্য, কাস্টমার, ডিলার ও কর্মচারী মুছে যাবে। দোকানের তথ্য থাকবে। এটি আর ফেরানো যাবে না।',
                      confirmLabel: 'সব মুছে ফেলুন',
                      destructive: true,
                    );
                    if (!yes) return;
                    await ledger.clearEntries();
                    if (context.mounted) {
                      showSnack(context, 'সব হিসাব মুছে ফেলা হয়েছে');
                    }
                  },
            icon: const Icon(Icons.delete_forever_outlined),
            label: const Text('সব হিসাব মুছে নতুন করে শুরু'),
          ),
        ],
      ),
    );
  }
}

class HelpScreen extends StatelessWidget {
  const HelpScreen({super.key});

  static const _topics = <(String, String)>[
    (
      'কীভাবে পণ্য বিক্রি লিখব?',
      'হোম থেকে "বিক্রি করি" চাপুন। কাস্টমার বেছে নিন (নগদ কাস্টমার হলে দরকার নেই), "পণ্য যোগ করুন" দিয়ে পণ্য ও পরিমাণ দিন, তারপর "বিক্রি শেষ করুন" চাপুন। স্টক নিজে থেকেই কমে যাবে।',
    ),
    (
      'পণ্য না বেছে শুধু টাকা লেখা যায়?',
      'যায়। হোম থেকে "দ্রুত লিখুন" চাপুন, টাকার অঙ্ক দিন ও সেভ করুন। বাকি হলে কাস্টমার বেছে "পুরোটাই বাকি" দিন। কাস্টমারের খাতা থেকেও "দ্রুত বাকি লিখুন" চাপা যায়। এভাবে লিখলে স্টক বদলায় না।',
    ),
    (
      'বাকিতে বিক্রি কীভাবে লিখব?',
      'বিক্রির পাতায় উপরে "বাকি বিক্রি" বেছে নিন ও কাস্টমার ঠিক করুন। কাস্টমার যত টাকা দিয়েছেন তা লিখুন; বাকিটা তার খাতায় যোগ হবে।',
    ),
    (
      'কাস্টমার বাকির টাকা দিলে কী করব?',
      '"কাস্টমার" ট্যাব থেকে কাস্টমারের নাম চাপুন, তারপর "টাকা পেয়েছি"। টাকার পরিমাণ লিখে সেভ করলে বাকি কমে যাবে।',
    ),
    (
      'ডিলারের কাছ থেকে পণ্য কিনলে?',
      'হোম থেকে "পণ্য কিনি" চাপুন। ডিলার, পণ্য, পরিমাণ ও কেনার দর দিন। এখন যত টাকা দিলেন তা লিখুন; বাকিটা ডিলারের দেনা হিসেবে থাকবে এবং স্টক বেড়ে যাবে।',
    ),
    (
      'ক্যাশ বাক্সের টাকা খাতার সাথে মিলছে না?',
      'হোমের "ক্যাশে জমা" চেপে "মিলান" চাপুন এবং গুনে পাওয়া টাকা লিখুন।',
    ),
    (
      'ভুল এন্ট্রি হলে কী করব?',
      'লেনদেনটি খুলে উপরের ডান কোণের মেনু থেকে "লেনদেন মুছুন" চাপুন। টাকা, বাকি ও স্টক আগের অবস্থায় ফিরে যাবে।',
    ),
    (
      'লাভ কীভাবে হিসাব হয়?',
      'রিপোর্টে লাভ = ওই সময়ের মোট বিক্রি − পণ্য কেনা − দোকানের খরচ। এটি আনুমানিক হিসাব; মজুদ পণ্যের দাম এতে ধরা হয় না।',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: const Text('সাহায্য')),
      body: PageList(
        children: [
          const Text(
            'কীভাবে হিসাব রাখবেন',
            style: TextStyle(fontSize: 22, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 12),
          AppCard(
            padding: EdgeInsets.zero,
            child: Column(
              children: [
                for (final (q, a) in _topics)
                  ExpansionTile(
                    shape: const Border(),
                    title: Text(
                      q,
                      style: const TextStyle(fontWeight: FontWeight.w600),
                    ),
                    childrenPadding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
                    expandedCrossAxisAlignment: CrossAxisAlignment.start,
                    children: [Text(a, style: const TextStyle(fontSize: 15))],
                  ),
              ],
            ),
          ),
          if (supportPhone != null) ...[
            const SectionHeader('সরাসরি কথা বলুন'),
            RowGroup(
              children: [
                MenuRow(
                  icon: Icons.call_outlined,
                  title: 'সাপোর্টে ফোন করুন',
                  subtitle: prettyPhone(supportPhone!),
                  onTap: () => callPhone(context, supportPhone!),
                ),
                MenuRow(
                  icon: Icons.chat_outlined,
                  title: 'হোয়াটসঅ্যাপে লিখুন',
                  onTap: () => openWhatsApp(context, supportPhone!, ''),
                ),
              ],
            ),
          ],
          const SectionHeader('অ্যাপে সমস্যা হলে'),
          const ProblemReportCard(),
        ],
      ),
    );
  }
}

/// Shows how many unexpected errors the app has kept on this phone and lets
/// the shopkeeper copy or send them. Nothing is sent on its own.
class ProblemReportCard extends StatefulWidget {
  const ProblemReportCard({super.key});

  @override
  State<ProblemReportCard> createState() => _ProblemReportCardState();
}

class _ProblemReportCardState extends State<ProblemReportCard> {
  List<ErrorEntry>? _entries;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final entries = await ErrorLog.read();
    if (mounted) setState(() => _entries = entries);
  }

  Future<void> _clear() async {
    await ErrorLog.clear();
    await _load();
    if (mounted) showSnack(context, 'সমস্যার তালিকা মুছে ফেলা হয়েছে');
  }

  @override
  Widget build(BuildContext context) {
    final entries = _entries;
    if (entries == null) return const SizedBox.shrink();
    final phone = supportPhone;
    final report = ErrorLog.report(entries, version: appVersion);
    return AppCard(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Text(
            entries.isEmpty
                ? 'অ্যাপে কোনো সমস্যা ধরা পড়েনি'
                : '${bn(entries.length)}টি সমস্যা ধরা পড়েছে',
            style: const TextStyle(fontSize: 17, fontWeight: FontWeight.w700),
          ),
          const SizedBox(height: 4),
          Text(
            entries.isEmpty
                ? 'অ্যাপ হঠাৎ আটকে গেলে বা ভুল দেখালে তার বিবরণ এই ফোনে জমা থাকবে। এখান থেকে তা পাঠাতে পারবেন।'
                : 'শেষটি ${bnDay(entries.first.at)}, ${bnTime(entries.first.at)}। রিপোর্টে শুধু সমস্যার সময় ও কোডের জায়গা থাকে; কাস্টমারের নাম বা টাকার হিসাব থাকে না। আপনি না পাঠালে এটি ফোনের বাইরে যায় না।',
            style: AppText.muted,
          ),
          if (entries.isNotEmpty) ...[
            const SizedBox(height: 12),
            if (phone != null) ...[
              FilledButton.icon(
                onPressed: () => openWhatsApp(
                  context,
                  phone,
                  // Long reports would not fit in a link.
                  report.length > 1500 ? report.substring(0, 1500) : report,
                ),
                icon: const Icon(Icons.send_outlined),
                label: const FittedBox(child: Text('হোয়াটসঅ্যাপে পাঠান')),
              ),
              const SizedBox(height: 8),
            ],
            Row(
              children: [
                Expanded(
                  child: OutlinedButton.icon(
                    onPressed: () => copyText(context, report),
                    icon: const Icon(Icons.copy_outlined),
                    label: const FittedBox(child: Text('রিপোর্ট কপি করুন')),
                  ),
                ),
                const SizedBox(width: 12),
                Expanded(
                  child: OutlinedButton(
                    onPressed: _clear,
                    child: const FittedBox(child: Text('তালিকা মুছুন')),
                  ),
                ),
              ],
            ),
          ],
        ],
      ),
    );
  }
}
