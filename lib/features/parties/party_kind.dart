import '../../core/ui.dart';

/// Customers and suppliers share the same screens; this holds what differs.
enum PartyKind { customer, supplier }

extension PartyKindX on PartyKind {
  bool get isCustomer => this == PartyKind.customer;
  String get base => isCustomer ? '/customers' : '/suppliers';
  Tone get tone => isCustomer ? Tone.amber : Tone.red;

  String get listTitle => isCustomer ? 'কাস্টমার' : 'ডিলার';
  String get totalLabel => isCustomer ? 'মোট বাকি পাওনা' : 'মোট দিতে হবে';
  String get dueLabel => isCustomer ? 'বাকি' : 'দিতে হবে';
  String get dueFilter => isCustomer ? 'বাকি আছে' : 'দিতে হবে';
  String get clearLabel => isCustomer ? 'বাকি নেই' : 'পরিশোধিত';
  String get noun => isCustomer ? 'কাস্টমার' : 'ডিলার';
  String get addLabel => 'নতুন $noun';
  String get searchHint => 'নাম বা মোবাইল নম্বর দিয়ে খুঁজুন';

  List<Party> list(LedgerData d) => isCustomer ? d.customers : d.suppliers;
  Party? find(LedgerData d, String id) =>
      isCustomer ? d.customer(id) : d.supplier(id);
}
