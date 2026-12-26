import 'package:flutter/services.dart';

import '../../core/ui.dart';

const _roles = <(String, Set<Permission>)>[
  ('শুধু বিক্রি', {Permission.sell}),
  ('বিক্রি + পণ্য কেনা', {Permission.sell, Permission.buy}),
  ('ম্যানেজার (সব কাজ)', {...Permission.values}),
];

String roleName(Set<Permission> p) {
  for (final (name, set) in _roles) {
    if (set.length == p.length && set.containsAll(p)) return name;
  }
  return 'নিজস্ব অনুমতি';
}

/// Who works in the shop and what each person is allowed to do.
class StaffScreen extends ConsumerWidget {
  const StaffScreen({super.key});

  Future<void> _edit(BuildContext context, [Staff? staff]) =>
      showAppSheet<void>(
        context,
        title: staff == null
            ? 'নতুন কর্মচারী যোগ করুন'
            : 'কর্মচারীর কাজের অনুমতি',
        subtitle: staff?.name,
        builder: (_) => _StaffForm(existing: staff),
      );

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final staff = ref.watch(ledgerProvider.select((d) => d.staff));
    final ownerPin = ref.watch(
      ledgerProvider.select((d) => d.settings.pin != null),
    );
    final ledger = ref.read(ledgerProvider.notifier);
    return Scaffold(
      appBar: AppBar(
        title: const Text('কর্মচারী'),
        actions: [
          TextButton.icon(
            onPressed: () => _edit(context),
            icon: const Icon(Icons.person_add_alt),
            label: const Text('নতুন'),
          ),
          const SizedBox(width: 8),
        ],
      ),
      body: PageList(
        children: [
          if (ownerPin)
            const ToneBanner(
              tone: Tone.blue,
              text: 'কর্মচারী নিজের পিন দিয়ে অ্যাপ খুললে শুধু অনুমতি দেওয়া কাজগুলোই করতে পারবে। ফোন হাতে দেওয়ার আগে "আরও" থেকে অ্যাপ লক করুন।',
            )
          else
            ToneBanner(
              tone: Tone.amber,
              icon: Icons.lock_open,
              text: 'মালিকের পিন চালু না থাকলে অ্যাপ সবার জন্য খোলা থাকে, অনুমতি কাজ করে না। আগে মালিকের পিন চালু করুন।',
              trailing: TextButton(
                onPressed: () => context.push('/settings/security'),
                child: const Text('পিন দিন'),
              ),
            ),
          const SizedBox(height: 12),
          if (staff.isEmpty)
            AppCard(
              child: EmptyState(
                icon: Icons.badge_outlined,
                title: 'এখনও কোনো কর্মচারী নেই',
                message: 'কে দোকানে কী করতে পারবে তা এখানে ঠিক করুন।',
                actionLabel: 'কর্মচারী যোগ করুন',
                onAction: () => _edit(context),
              ),
            ),
          for (final s in staff)
            Padding(
              padding: const EdgeInsets.only(bottom: 12),
              child: AppCard(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Avatar(s.name, tone: s.active ? Tone.green : Tone.grey),
                        const SizedBox(width: 12),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(
                                s.name,
                                style: const TextStyle(
                                  fontSize: 17,
                                  fontWeight: FontWeight.w700,
                                ),
                              ),
                              Text(
                                [
                                  roleName(s.permissions),
                                  if (s.phone.isNotEmpty) prettyPhone(s.phone),
                                ].join(' • '),
                                style: AppText.muted,
                              ),
                            ],
                          ),
                        ),
                        Switch(
                          value: s.active,
                          onChanged: (v) =>
                              ledger.saveStaff(s.copyWith(active: v)),
                        ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Wrap(
                      spacing: 6,
                      runSpacing: 6,
                      children: [
                        StatusChip(
                          s.pin == null ? 'নিজের পিন নেই' : 'নিজের পিন আছে',
                          tone: s.pin == null ? Tone.amber : Tone.blue,
                          icon: s.pin == null ? Icons.lock_open : Icons.lock,
                        ),
                        for (final p in Permission.values)
                          StatusChip(
                            p.label,
                            tone: s.permissions.contains(p)
                                ? Tone.green
                                : Tone.grey,
                            icon: s.permissions.contains(p)
                                ? Icons.check
                                : Icons.block,
                          ),
                      ],
                    ),
                    const SizedBox(height: 10),
                    Row(
                      children: [
                        Expanded(
                          child: OutlinedButton(
                            style: OutlinedButton.styleFrom(
                              minimumSize: const Size(48, 48),
                            ),
                            onPressed: () => _edit(context, s),
                            child: const Text('ক্ষমতা বদলান'),
                          ),
                        ),
                        IconButton(
                          tooltip: 'মুছে ফেলুন',
                          onPressed: () async {
                            final yes = await confirmDialog(
                              context,
                              title: '${s.name}-কে বাদ দেবেন?',
                              message: 'কর্মচারীর তালিকা থেকে মুছে যাবে।',
                              confirmLabel: 'বাদ দিন',
                              destructive: true,
                            );
                            if (yes) await ledger.removeStaff(s.id);
                          },
                          icon: const Icon(
                            Icons.delete_outline,
                            color: AppColors.red,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}

class _StaffForm extends ConsumerStatefulWidget {
  const _StaffForm({this.existing});
  final Staff? existing;

  @override
  ConsumerState<_StaffForm> createState() => _StaffFormState();
}

class _StaffFormState extends ConsumerState<_StaffForm> with SubmitOnce {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  final _pin = TextEditingController();
  late Set<Permission> _perms = {
    ...(widget.existing?.permissions ?? _roles.first.$2),
  };

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _pin.dispose();
    super.dispose();
  }

  Future<void> _save() => once(_submit);

  /// A PIN identifies one person, so it may not match the owner's or
  /// another staff member's.
  String? _checkPin(String? v) {
    final pin = en(v ?? '');
    if (pin.isEmpty) return null;
    if (pin.length != 4) return '৪ সংখ্যার পিন দিন';
    final d = ref.read(ledgerProvider);
    final taken =
        pinMatches(d.settings.pin, pin) ||
        d.staff.any(
          (s) => s.id != widget.existing?.id && pinMatches(s.pin, pin),
        );
    return taken ? 'এই পিনটি অন্য কেউ ব্যবহার করছে, অন্য পিন দিন' : null;
  }

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final staff = Staff(
      id: widget.existing?.id ?? newId(),
      name: _name.text.trim(),
      phone: normalizePhone(_phone.text) ?? '',
      permissions: _perms,
      active: widget.existing?.active ?? true,
      pin: _pin.text.isEmpty ? widget.existing?.pin : hashPin(en(_pin.text)),
    );
    final ok = await guard(
      context,
      () => ref.read(ledgerProvider.notifier).saveStaff(staff),
      success: 'কর্মচারীর তথ্য সেভ হয়েছে',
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
            'কর্মচারীর পূর্ণ নাম',
            required: true,
            child: TextFormField(
              controller: _name,
              textInputAction: TextInputAction.next,
              validator: (v) => requiredText(v, message: 'নাম লিখুন'),
            ),
          ),
          Labeled(
            'মোবাইল নম্বর',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯+\- ]')),
              ],
              validator: (v) => phoneValidator(v, optional: true),
              decoration: const InputDecoration(hintText: '01XXXXXXXXX'),
            ),
          ),
          Labeled(
            widget.existing?.pin == null ? 'অ্যাপ খোলার পিন' : 'নতুন পিন',
            hint: widget.existing?.pin == null
                ? '(৪ সংখ্যা, ঐচ্ছিক)'
                : '(বদলাতে চাইলে লিখুন)',
            child: TextFormField(
              controller: _pin,
              obscureText: true,
              keyboardType: TextInputType.number,
              maxLength: 4,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯]')),
              ],
              validator: _checkPin,
              decoration: const InputDecoration(
                counterText: '',
                hintText: '••••',
                helperText: 'এই পিন দিয়ে ঢুকলে শুধু নিচের কাজগুলো করা যাবে',
              ),
            ),
          ),
          Labeled(
            'কাজের ধরন',
            child: ChoiceChips<String>(
              wrap: true,
              options: [for (final (name, _) in _roles) (name, name)],
              selected: roleName(_perms),
              onSelected: (name) => setState(
                () => _perms = {..._roles.firstWhere((r) => r.$1 == name).$2},
              ),
            ),
          ),
          const Text('দোকানে কী কী কাজ করতে পারবে?', style: AppText.label),
          for (final p in Permission.values)
            CheckboxListTile(
              contentPadding: EdgeInsets.zero,
              controlAffinity: ListTileControlAffinity.leading,
              value: _perms.contains(p),
              title: Text(
                p.label,
                style: const TextStyle(fontWeight: FontWeight.w600),
              ),
              subtitle: Text(p.hint),
              onChanged: (v) =>
                  setState(() => v == true ? _perms.add(p) : _perms.remove(p)),
            ),
          const SizedBox(height: 12),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('সংরক্ষণ করুন'),
          ),
        ],
      ),
    );
  }
}
