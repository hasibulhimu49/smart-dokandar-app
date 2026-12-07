import 'package:flutter/services.dart';

import '../../core/ui.dart';
import 'party_kind.dart';

/// Adds or edits a customer or supplier. Returns the saved party.
Future<Party?> showPartyForm(
  BuildContext context,
  PartyKind kind, {
  Party? existing,
}) {
  return showAppSheet<Party>(
    context,
    title: existing == null ? kind.addLabel : '${kind.noun}ের তথ্য বদলান',
    builder: (_) => _PartyForm(kind: kind, existing: existing),
  );
}

class _PartyForm extends ConsumerStatefulWidget {
  const _PartyForm({required this.kind, this.existing});
  final PartyKind kind;
  final Party? existing;

  @override
  ConsumerState<_PartyForm> createState() => _PartyFormState();
}

class _PartyFormState extends ConsumerState<_PartyForm> with SubmitOnce {
  final _form = GlobalKey<FormState>();
  late final _name = TextEditingController(text: widget.existing?.name);
  late final _phone = TextEditingController(text: widget.existing?.phone);
  late final _address = TextEditingController(text: widget.existing?.address);
  final _due = TextEditingController();

  @override
  void dispose() {
    _name.dispose();
    _phone.dispose();
    _address.dispose();
    _due.dispose();
    super.dispose();
  }

  Future<void> _save() => once(_submit);

  Future<void> _submit() async {
    if (!_form.currentState!.validate()) return;
    final party = Party(
      id: widget.existing?.id ?? newId(),
      name: _name.text.trim(),
      phone: normalizePhone(_phone.text) ?? '',
      address: _address.text.trim(),
    );
    final opening = parseNum(_due.text) ?? 0;
    final ledger = ref.read(ledgerProvider.notifier);
    final ok = await guard(
      context,
      () => widget.kind.isCustomer
          ? ledger.saveCustomer(party, openingDue: opening)
          : ledger.saveSupplier(party, openingDue: opening),
    );
    if (ok && mounted) Navigator.pop(context, party);
  }

  @override
  Widget build(BuildContext context) {
    final kind = widget.kind;
    return Form(
      key: _form,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          Labeled(
            kind.isCustomer ? 'কাস্টমারের নাম' : 'পাইকার / প্রতিষ্ঠানের নাম',
            required: true,
            child: TextFormField(
              controller: _name,
              autofocus: widget.existing == null,
              textInputAction: TextInputAction.next,
              validator: (v) => requiredText(v, message: 'নাম লিখুন'),
              decoration: InputDecoration(
                hintText: kind.isCustomer
                    ? 'যেমন: রহিম ভাই'
                    : 'যেমন: মেসার্স ভাই ভাই ট্রেডার্স',
              ),
            ),
          ),
          Labeled(
            'মোবাইল নম্বর',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(
              controller: _phone,
              keyboardType: TextInputType.phone,
              textInputAction: TextInputAction.next,
              inputFormatters: [
                FilteringTextInputFormatter.allow(RegExp(r'[0-9০-৯+\- ]')),
              ],
              validator: (v) => phoneValidator(v, optional: true),
              decoration: const InputDecoration(hintText: '01XXXXXXXXX'),
            ),
          ),
          Labeled(
            kind.isCustomer ? 'ঠিকানা' : 'ঠিকানা / আড়তের নাম',
            hint: '(ঐচ্ছিক)',
            child: TextFormField(
              controller: _address,
              textInputAction: TextInputAction.next,
            ),
          ),
          if (widget.existing == null)
            Labeled(
              kind.isCustomer ? 'আগের কোনো বাকি থাকলে' : 'আগের কোনো দেনা থাকলে',
              hint: '(ঐচ্ছিক)',
              child: TextFormField(
                controller: _due,
                keyboardType: const TextInputType.numberWithOptions(
                  decimal: true,
                ),
                inputFormatters: numberInput,
                validator: (v) =>
                    amountValidator(v, optional: true, allowZero: true),
                decoration: const InputDecoration(
                  hintText: '০',
                  prefixText: '৳ ',
                ),
              ),
            ),
          FilledButton(
            onPressed: busy ? null : _save,
            child: const Text('সংরক্ষণ করুন'),
          ),
        ],
      ),
    );
  }
}
