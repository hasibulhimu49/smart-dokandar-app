/// Bangla labels and icons for the ledger's enums.
library;

import 'package:material_ui/material_ui.dart';

import '../app/theme.dart';
import '../data/models.dart';
import 'format.dart';

extension PayMethodLabel on PayMethod {
  String get label => switch (this) {
    PayMethod.cash => 'নগদ ক্যাশ',
    PayMethod.mfs => 'বিকাশ / নগদ',
    PayMethod.bank => 'ব্যাংক / চেক',
  };
  IconData get icon => switch (this) {
    PayMethod.cash => Icons.payments_outlined,
    PayMethod.mfs => Icons.phone_android,
    PayMethod.bank => Icons.account_balance_outlined,
  };
}

extension TxnTypeLabel on TxnType {
  String get label => switch (this) {
    TxnType.sale => 'পণ্য বিক্রি',
    TxnType.purchase => 'পণ্য কেনা',
    TxnType.customerPayment => 'টাকা নিয়েছি',
    TxnType.supplierPayment => 'টাকা দিয়েছি',
    TxnType.expense => 'দোকানের খরচ',
    TxnType.customerOpening => 'আগের বাকি',
    TxnType.supplierOpening => 'আগের দেনা',
  };
  IconData get icon => switch (this) {
    TxnType.sale => Icons.shopping_bag_outlined,
    TxnType.purchase => Icons.local_shipping_outlined,
    TxnType.customerPayment => Icons.south_west,
    TxnType.supplierPayment => Icons.north_east,
    TxnType.expense => Icons.receipt_long_outlined,
    TxnType.customerOpening || TxnType.supplierOpening => Icons.history,
  };
  Tone get tone => switch (this) {
    TxnType.sale || TxnType.customerPayment => Tone.green,
    TxnType.purchase || TxnType.supplierPayment || TxnType.expense => Tone.red,
    TxnType.customerOpening || TxnType.supplierOpening => Tone.amber,
  };
}

extension TxnLabel on Txn {
  /// Headline for a ledger row.
  String get title => switch (type) {
    TxnType.sale => 'বিক্রি — ${partyName ?? 'নগদ কাস্টমার'}',
    TxnType.purchase => 'পণ্য কেনা — ${partyName ?? ''}',
    TxnType.customerPayment => '${partyName ?? ''} টাকা দিয়েছে',
    TxnType.supplierPayment => '${partyName ?? ''}-কে টাকা দিয়েছি',
    TxnType.expense => 'খরচ — ${category ?? 'অন্যান্য'}',
    TxnType.customerOpening => 'আগের বাকি — ${partyName ?? ''}',
    TxnType.supplierOpening => 'আগের দেনা — ${partyName ?? ''}',
  };

  /// Short description of what the entry contains.
  String get summary {
    if (items.isNotEmpty) {
      final names = items.take(2).map((e) => e.name).join(', ');
      return items.length > 2 ? '$names +${bn(items.length - 2)}' : names;
    }
    if (isQuickSale) return note.isEmpty ? 'পণ্যের তালিকা ছাড়া' : note;
    return note;
  }

  /// A sale written by its amount alone, with no list of goods.
  bool get isQuickSale => type == TxnType.sale && items.isEmpty;
}

extension StockStatusLabel on StockStatus {
  String get label => switch (this) {
    StockStatus.ok => 'পর্যাপ্ত',
    StockStatus.low => 'কমতি',
    StockStatus.out => 'শেষ',
  };
  Tone get tone => switch (this) {
    StockStatus.ok => Tone.green,
    StockStatus.low => Tone.amber,
    StockStatus.out => Tone.red,
  };
}

extension MoveReasonLabel on MoveReason {
  String get label => switch (this) {
    MoveReason.opening => 'শুরুর স্টক',
    MoveReason.purchase => 'পণ্য কেনা',
    MoveReason.add => 'স্টক যোগ',
    MoveReason.sale => 'বিক্রি',
    MoveReason.adjust => 'স্টক সমন্বয়',
  };
}

extension PermissionLabel on Permission {
  String get label => switch (this) {
    Permission.sell => 'পণ্য বিক্রি',
    Permission.buy => 'পণ্য কেনা',
    Permission.price => 'দাম পরিবর্তন',
    Permission.expense => 'খরচ যোগ',
    Permission.reports => 'রিপোর্ট দেখা',
    Permission.delete => 'লেনদেন মুছে ফেলা',
  };
  String get hint => switch (this) {
    Permission.sell => 'কাস্টমারের কাছে পণ্য বিক্রি ও টাকা নেওয়া',
    Permission.buy => 'ডিলারের থেকে পণ্য বুঝে নেওয়া ও স্টক তোলা',
    Permission.price => 'পণ্যের কেনা ও বিক্রির দাম বদলানো',
    Permission.expense => 'দোকানের দৈনন্দিন খরচ লেখা',
    Permission.reports => 'লাভ-ক্ষতি ও ব্যবসার রিপোর্ট দেখা',
    Permission.delete => 'ভুল এন্ট্রি মুছে ফেলা',
  };
}

const shopTypes = [
  'মুদি ও জেনারেল স্টোর',
  'ফার্মেসি',
  'কাপড়ের দোকান',
  'ইলেকট্রনিক্স ও মোবাইল',
  'অন্যান্য',
];

const productUnits = [
  'কেজি',
  'লিটার',
  'পিস',
  'প্যাকেট',
  'ডজন',
  'বোতল',
  'বস্তা',
];

const expenseCategories = [
  'চা/নাস্তা',
  'বিদ্যুৎ বিল',
  'দোকান ভাড়া',
  'কর্মচারীর বেতন',
  'যাতায়াত',
  'অন্যান্য',
];
