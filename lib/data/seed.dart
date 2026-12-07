/// Sample ledger entries so a new shop is not empty on first launch.
///
/// Built by running the same operations the app uses, so every balance and
/// stock figure is consistent. Sample people have no phone numbers on purpose:
/// reminders must never be sent to a made-up number.
library;

import 'ledger_ops.dart';
import 'models.dart';

LedgerData withSampleData(LedgerData base, {DateTime? now}) {
  final n = now ?? DateTime.now();
  DateTime at(int daysAgo, int hour, [int minute = 0]) {
    final d = n.subtract(Duration(days: daysAgo));
    final t = DateTime(d.year, d.month, d.day, hour, minute);
    // Never create entries in the future.
    return t.isAfter(n) ? n.subtract(Duration(minutes: 5 * (24 - hour))) : t;
  }

  const abc = Party(
    id: 'sample-s1',
    name: 'এবিসি ট্রেডার্স',
    address: 'বাদামতলী',
  );
  const karimWs = Party(
    id: 'sample-s2',
    name: 'করিম হোলসেল',
    address: 'মৌলভীবাজার',
  );
  const rahim = Party(
    id: 'sample-c1',
    name: 'রহিম ভাই',
    address: 'পশ্চিম পাড়া',
  );
  const karim = Party(id: 'sample-c2', name: 'করিম চাচা');
  const sumon = Party(id: 'sample-c3', name: 'সুমন মিয়া');

  Product p(
    String id,
    String name,
    String unit,
    double sale,
    double buy,
    double alert, [
    String? supplierId,
  ]) => Product(
    id: id,
    name: name,
    unit: unit,
    salePrice: sale,
    buyPrice: buy,
    alertLevel: alert,
    supplierId: supplierId,
  );

  final rice = p('sample-p1', 'চাল (মিনিকেট)', 'কেজি', 65, 58, 10, abc.id);
  final oil = p('sample-p2', 'সয়াবিন তেল', 'লিটার', 190, 175, 10, abc.id);
  final sugar = p('sample-p3', 'চিনি', 'কেজি', 130, 120, 5, karimWs.id);
  final flour = p('sample-p4', 'আটা', 'কেজি', 55, 48, 5, karimWs.id);
  final lentil = p('sample-p5', 'মসুর ডাল', 'কেজি', 140, 125, 5);
  final salt = p('sample-p6', 'লবণ', 'প্যাকেট', 40, 34, 5);

  LineItem line(Product pr, double q, {bool buy = false}) => LineItem(
    productId: pr.id,
    name: pr.name,
    unit: pr.unit,
    qty: q,
    price: buy ? pr.buyPrice : pr.salePrice,
  );

  var d = base;
  d = d.saveSupplier(abc).saveSupplier(karimWs);
  d = d.saveCustomer(rahim).saveCustomer(karim).saveCustomer(sumon);
  for (final pr in [rice, oil, sugar, flour, lentil, salt]) {
    d = d.saveProduct(pr, at: at(12, 9));
  }
  d = d.copyWith(settings: d.settings.copyWith(openingCash: 15000));

  d = d
      .recordPurchase(
        supplier: abc,
        items: [line(rice, 100, buy: true), line(oil, 30, buy: true)],
        paid: 11050,
        note: 'চালান #CH-398',
        at: at(10, 10),
      )
      .$1;
  d = d
      .recordPurchase(
        supplier: karimWs,
        items: [line(sugar, 25, buy: true), line(flour, 10, buy: true)],
        paid: 3480,
        at: at(10, 11, 30),
      )
      .$1;
  d = d.moveStock(
    productId: lentil.id,
    delta: 18,
    reason: MoveReason.add,
    note: 'শুরুর স্টক',
    at: at(10, 12),
  );
  d = d.moveStock(
    productId: salt.id,
    delta: 20,
    reason: MoveReason.add,
    note: 'শুরুর স্টক',
    at: at(10, 12),
  );

  d = d
      .recordSale(
        customer: rahim,
        items: [line(rice, 10), line(sugar, 2)],
        paid: 0,
        at: at(9, 18, 20),
      )
      .$1;
  d = d
      .recordSale(
        customer: karim,
        items: [line(oil, 2), line(lentil, 1)],
        paid: 20,
        at: at(4, 17),
      )
      .$1;
  d = d
      .recordSale(
        customer: sumon,
        items: [line(flour, 5), line(salt, 2)],
        paid: 355,
        at: at(3, 11),
      )
      .$1;
  d = d
      .recordSale(
        items: [line(rice, 50), line(oil, 18), line(sugar, 12)],
        paid: 8230,
        at: at(2, 13),
      )
      .$1;
  d = d.recordExpense(category: 'বিদ্যুৎ বিল', amount: 1200, at: at(2, 15));
  d = d
      .recordSale(
        items: [line(flour, 5), line(rice, 15)],
        paid: 1250,
        at: at(1, 12, 30),
      )
      .$1;
  d = d
      .recordPurchase(
        supplier: abc,
        items: [line(rice, 50, buy: true)],
        paid: 1100,
        note: 'চালান #CH-450',
        at: at(1, 16),
      )
      .$1;

  d = d.recordExpense(category: 'চা/নাস্তা', amount: 120, at: at(0, 9));
  d = d
      .recordCustomerPayment(customer: rahim, amount: 300, at: at(0, 9, 40))
      .$1;
  d = d
      .recordSale(
        customer: rahim,
        items: [line(rice, 5), line(oil, 2)],
        paid: 500,
        at: at(0, 10, 30),
      )
      .$1;
  d = d
      .recordSale(
        items: [line(sugar, 3), line(lentil, 2), line(salt, 3)],
        paid: 790,
        method: PayMethod.mfs,
        at: at(0, 11, 15),
      )
      .$1;

  // Keep the newest-first order even if early-morning clamping moved a date.
  final txns = [...d.txns]..sort((a, b) => b.date.compareTo(a.date));
  final moves = [...d.moves]..sort((a, b) => b.date.compareTo(a.date));
  return d.copyWith(txns: txns, moves: moves);
}
