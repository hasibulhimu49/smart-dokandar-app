import 'package:flutter_test/flutter_test.dart';
import 'package:smartdokandar_app/app/router.dart';
import 'package:smartdokandar_app/core/format.dart';
import 'package:smartdokandar_app/data/ledger_ops.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/seed.dart';
import 'package:smartdokandar_app/features/home/alerts.dart';
import 'package:smartdokandar_app/features/money/txn_filter.dart';
import 'package:smartdokandar_app/features/reports/report.dart';

const _rahim = Party(id: 'c1', name: 'রহিম');
const _abc = Party(id: 's1', name: 'ABC');
const _rice = Product(
  id: 'p1',
  name: 'চাল',
  unit: 'কেজি',
  salePrice: 65,
  buyPrice: 58,
  stock: 25,
  alertLevel: 10,
);

LineItem _line(double q, {double price = 65}) =>
    LineItem(productId: 'p1', name: 'চাল', unit: 'কেজি', qty: q, price: price);

LedgerData _base() => const LedgerData()
    .saveCustomer(_rahim)
    .saveSupplier(_abc)
    .saveProduct(_rice);

void main() {
  group('format', () {
    test('money uses Bangla digits and lakh grouping', () {
      expect(taka(125000), '৳ ১,২৫,০০০');
      expect(taka(8450), '৳ ৮,৪৫০');
      expect(taka(-500), '-৳ ৫০০');
      expect(taka(550, signed: true), '+৳ ৫৫০');
      expect(taka(12.5), '৳ ১২.৫');
    });

    test('numbers typed in Bangla digits are understood', () {
      expect(parseNum('১,২৫০'), 1250);
      expect(parseNum('12.5'), 12.5);
      expect(parseNum(''), isNull);
      expect(parseNum('abc'), isNull);
    });

    test('phone numbers are normalised or rejected', () {
      expect(normalizePhone('01712-345678'), '01712345678');
      expect(normalizePhone('+8801712345678'), '01712345678');
      expect(normalizePhone('০১৭১২৩৪৫৬৭৮'), '01712345678');
      expect(normalizePhone('12345'), isNull);
      expect(phoneValidator(''), isNotNull);
      expect(phoneValidator('', optional: true), isNull);
    });

    test('amount validator enforces a maximum', () {
      expect(amountValidator('500', max: 1000), isNull);
      expect(amountValidator('1500', max: 1000), isNotNull);
      expect(amountValidator('0'), isNotNull);
      expect(amountValidator('0', allowZero: true), isNull);
    });
  });

  group('sales', () {
    test('a part-paid sale lowers stock, adds cash and adds due', () {
      final (d, txn) = _base().recordSale(
        customer: _rahim,
        items: [_line(5)],
        paid: 200,
      );
      expect(txn.total, 325);
      expect(txn.memoNo, 1001);
      expect(d.nextMemo, 1002);
      expect(d.product('p1')!.stock, 20);
      expect(d.partyDue('c1'), 125);
      expect(d.cashInHand, 200);
      expect(d.movesOf('p1').first.qty, -5);
    });

    test('credit without a customer is refused', () {
      expect(
        () => _base().recordSale(items: [_line(1)], paid: 0),
        throwsA(isA<LedgerException>()),
      );
    });

    test('paying more than the bill is refused', () {
      expect(
        () => _base().recordSale(items: [_line(1)], paid: 100),
        throwsA(isA<LedgerException>()),
      );
    });

    test('mobile-banking sales do not count as drawer cash', () {
      final (d, _) = _base().recordSale(
        items: [_line(2)],
        paid: 130,
        method: PayMethod.mfs,
      );
      expect(d.cashInHand, 0);
      expect(d.txns.moneyIn, 130);
    });
  });

  group('payments', () {
    test('customer payment lowers the due and cannot exceed it', () {
      var d = _base()
          .recordSale(customer: _rahim, items: [_line(4)], paid: 0)
          .$1;
      expect(d.partyDue('c1'), 260);
      d = d.recordCustomerPayment(customer: _rahim, amount: 100).$1;
      expect(d.partyDue('c1'), 160);
      expect(d.cashInHand, 100);
      expect(
        () => d.recordCustomerPayment(customer: _rahim, amount: 500),
        throwsA(isA<LedgerException>()),
      );
    });
  });

  group('purchases', () {
    test('purchase raises stock, supplier debt and updates buy price', () {
      final (d, _) = _base().recordPurchase(
        supplier: _abc,
        items: [_line(50, price: 60)],
        paid: 1000,
      );
      expect(d.product('p1')!.stock, 75);
      expect(d.product('p1')!.buyPrice, 60);
      expect(d.product('p1')!.supplierId, 's1');
      expect(d.partyDue('s1'), 2000);
      expect(d.cashInHand, -1000);
      final paid = d.recordSupplierPayment(supplier: _abc, amount: 2000).$1;
      expect(paid.partyDue('s1'), 0);
    });
  });

  group('corrections', () {
    test('deleting a sale restores stock, cash and due', () {
      final (d, txn) = _base().recordSale(
        customer: _rahim,
        items: [_line(5)],
        paid: 200,
      );
      final undone = d.deleteTxn(txn.id);
      expect(undone.product('p1')!.stock, 25);
      expect(undone.partyDue('c1'), 0);
      expect(undone.cashInHand, 0);
      expect(undone.movesOf('p1').where((m) => m.txnId == txn.id), isEmpty);
    });

    test('a sale cannot be deleted once its due was collected', () {
      var (d, sale) = _base().recordSale(
        customer: _rahim,
        items: [_line(2)],
        paid: 0,
      );
      d = d.recordCustomerPayment(customer: _rahim, amount: 130).$1;
      expect(() => d.deleteTxn(sale.id), throwsA(isA<LedgerException>()));
    });

    test('stock cannot be adjusted below zero', () {
      expect(
        () => _base().moveStock(
          productId: 'p1',
          delta: -30,
          reason: MoveReason.adjust,
        ),
        throwsA(isA<LedgerException>()),
      );
    });

    test('cash reconcile makes the drawer match the count', () {
      final d = _base().recordSale(items: [_line(2)], paid: 130).$1;
      expect(d.reconcileCash(500).cashInHand, 500);
    });

    test('customers with a balance cannot be removed', () {
      final d = _base().saveCustomer(
        const Party(id: 'c2', name: 'করিম'),
        openingDue: 300,
      );
      expect(d.partyDue('c2'), 300);
      expect(() => d.removeCustomer('c2'), throwsA(isA<LedgerException>()));
      expect(d.removeCustomer('c1').customers.length, 1);
    });

    test('duplicate product names are refused', () {
      expect(
        () =>
            _base().saveProduct(_rice.copyWith(name: 'চাল ').copyWithId('p2')),
        throwsA(isA<LedgerException>()),
      );
    });
  });

  group('derived views', () {
    final now = DateTime(2026, 9, 18, 15);
    final d = withSampleData(const LedgerData(), now: now);

    test('sample data is internally consistent', () {
      expect(d.products.every((p) => p.stock >= 0), isTrue);
      expect(d.product('sample-p1')!.stock, 70);
      expect(d.product('sample-p4')!.status, StockStatus.out);
      expect(d.product('sample-p2')!.status, StockStatus.low);
      expect(d.partyDue('sample-c1'), 815);
      expect(d.partyDue('sample-c2'), 500);
      expect(d.partyDue('sample-s1'), 1800);
      expect(d.totalCustomerDue, 1315);
      for (var i = 1; i < d.txns.length; i++) {
        expect(d.txns[i - 1].date.isBefore(d.txns[i].date), isFalse);
      }
    });

    test('ledger survives a JSON round trip', () {
      final copy = LedgerData.fromJson(d.toJson());
      expect(copy.txns.length, d.txns.length);
      expect(copy.cashInHand, d.cashInHand);
      expect(copy.partyDue('sample-c1'), 815);
      expect(copy.product('sample-p1')!.stock, 70);
    });

    test('alerts list stock-outs first and overdue customers', () {
      final alerts = buildAlerts(d, now: now);
      expect(alerts.first.route, '/stock/sample-p4');
      expect(alerts.any((a) => a.route == '/customers/sample-c1'), isTrue);
      expect(alerts.any((a) => a.route == '/suppliers/sample-s1'), isTrue);
    });

    test('transaction filter narrows by type, period and method', () {
      const all = TxnFilter(period: Period.all);
      expect(all.apply(d.txns, now: now).length, d.txns.length);
      final today = const TxnFilter().apply(d.txns, now: now);
      expect(today.length, 4);
      final sales = const TxnFilter(kind: TxnKind.sale).apply(d.txns, now: now);
      expect(sales.every((t) => t.type == TxnType.sale), isTrue);
      final mfs = const TxnFilter(
        period: Period.all,
        method: PayMethod.mfs,
      ).apply(d.txns, now: now);
      expect(mfs.length, 1);
      final search = const TxnFilter(
        period: Period.all,
        query: 'বিদ্যুৎ',
      ).apply(d.txns, now: now);
      expect(search.single.type, TxnType.expense);
    });

    test('report profit is sales minus purchases minus expenses', () {
      final r = buildReport(d, DateTime(2026, 9), DateTime(2026, 9, 19));
      expect(r.profit, r.sales - r.purchases - r.expenses);
      expect(r.expenses, 1320);
      expect(r.top.length, 3);
      expect(r.top.first.amount >= r.top.last.amount, isTrue);
    });
  });

  group('navigation gate', () {
    String? go(
      String loc, {
      bool s = true,
      bool shop = true,
      bool lock = false,
    }) => gateRedirect(location: loc, signedIn: s, hasShop: shop, locked: lock);

    test('signed-out users only reach login and OTP', () {
      expect(go('/home', s: false), '/login');
      expect(go('/login', s: false), isNull);
      expect(go('/otp', s: false), isNull);
    });

    test('a new account must set up the shop first', () {
      expect(go('/home', shop: false), '/setup');
      expect(go('/setup', shop: false), isNull);
    });

    test('a PIN-locked app shows only the lock screen', () {
      expect(go('/customers', lock: true), '/lock');
      expect(go('/lock', lock: true), isNull);
    });

    test('ready users are sent away from the gate screens', () {
      expect(go('/login'), '/home');
      expect(go('/lock'), '/home');
      expect(go('/sale'), isNull);
    });
  });
}

extension on Product {
  Product copyWithId(String id) => Product(
    id: id,
    name: name,
    unit: unit,
    salePrice: salePrice,
    buyPrice: buyPrice,
    stock: stock,
    alertLevel: alertLevel,
  );
}
