/// Pure business rules of the ledger: queries and state transitions.
///
/// Nothing here touches Flutter, storage or the clock unless a date is
/// omitted, so every rule can be unit-tested directly.
library;

import '../core/format.dart';
import 'models.dart';

/// A rule violation with a message that can be shown to the shopkeeper.
class LedgerException implements Exception {
  const LedgerException(this.message);
  final String message;
  @override
  String toString() => message;
}

int _idCounter = 0;

String newId() =>
    '${DateTime.now().microsecondsSinceEpoch.toRadixString(36)}-${(_idCounter++).toRadixString(36)}';

double _r(double v) => (v * 100).round() / 100;

extension LedgerQueries on LedgerData {
  Party? customer(String? id) => _find(customers, (e) => e.id == id);
  Party? supplier(String? id) => _find(suppliers, (e) => e.id == id);
  Product? product(String? id) => _find(products, (e) => e.id == id);
  Txn? txn(String? id) => _find(txns, (e) => e.id == id);

  static T? _find<T>(List<T> list, bool Function(T) test) {
    for (final e in list) {
      if (test(e)) return e;
    }
    return null;
  }

  /// Outstanding balance of a customer (they owe us) or supplier (we owe).
  double partyDue(String id) {
    var sum = 0.0;
    for (final t in txns) {
      if (t.partyId == id) sum += t.dueDelta;
    }
    return _r(sum);
  }

  /// Outstanding balance of every party, computed in one pass.
  Map<String, double> get dues {
    final sums = <String, double>{};
    for (final t in txns) {
      final id = t.partyId;
      if (id != null) sums[id] = (sums[id] ?? 0) + t.dueDelta;
    }
    return sums.map((k, v) => MapEntry(k, _r(v)));
  }

  double _total(List<Party> list) {
    final d = dues;
    return _r(list.fold(0.0, (s, p) => s + (d[p.id] ?? 0)));
  }

  int _withDue(List<Party> list) {
    final d = dues;
    return list.where((p) => (d[p.id] ?? 0) > 0).length;
  }

  double get totalCustomerDue => _total(customers);
  double get totalSupplierDue => _total(suppliers);
  int get customersWithDue => _withDue(customers);
  int get suppliersWithDue => _withDue(suppliers);

  /// Physical cash in the drawer: only cash-method entries count.
  double get cashInHand {
    var sum = settings.openingCash;
    for (final t in txns) {
      if (t.method == PayMethod.cash) sum += t.cashFlow;
    }
    return _r(sum);
  }

  List<Txn> txnsOf(String partyId) =>
      txns.where((t) => t.partyId == partyId).toList();

  /// Entries with from <= date < to.
  List<Txn> txnsBetween(DateTime from, DateTime to) =>
      txns.where((t) => !t.date.isBefore(from) && t.date.isBefore(to)).toList();

  List<Txn> txnsOn(DateTime day) {
    final start = dayStart(day);
    return txnsBetween(start, start.add(const Duration(days: 1)));
  }

  DateTime? lastTxnDate(String partyId) {
    for (final t in txns) {
      if (t.partyId == partyId) return t.date;
    }
    return null;
  }

  /// Date of the oldest entry since the party last had a zero balance.
  DateTime? dueSince(String partyId) {
    var balance = 0.0;
    DateTime? since;
    for (final t in txns.reversed) {
      if (t.partyId != partyId) continue;
      final before = balance;
      balance = _r(balance + t.dueDelta);
      if (before <= 0 && balance > 0) since = t.date;
      if (balance <= 0) since = null;
    }
    return since;
  }

  List<Product> get lowStock =>
      products.where((p) => p.status != StockStatus.ok).toList();

  double get stockValue => _r(products.fold(0.0, (s, p) => s + p.stockValue));

  List<StockMove> movesOf(String productId) =>
      moves.where((m) => m.productId == productId).toList();
}

extension TxnListTotals on Iterable<Txn> {
  double get salesTotal => _sum((t) => t.type == TxnType.sale ? t.total : 0);
  double get purchaseTotal =>
      _sum((t) => t.type == TxnType.purchase ? t.total : 0);
  double get expenseTotal =>
      _sum((t) => t.type == TxnType.expense ? t.total : 0);
  double get moneyIn => _sum((t) => t.cashFlow > 0 ? t.cashFlow : 0);
  double get moneyOut => _sum((t) => t.cashFlow < 0 ? -t.cashFlow : 0);

  double _sum(double Function(Txn) f) => _r(fold(0.0, (s, t) => s + f(t)));
}

extension LedgerOps on LedgerData {
  // ---- Sales ---------------------------------------------------------------

  /// Records a sale: stock goes down, [paid] enters the cash box and the
  /// unpaid part is added to the customer's due.
  (LedgerData, Txn) recordSale({
    Party? customer,
    required List<LineItem> items,
    required double paid,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) {
    if (items.isEmpty) {
      throw const LedgerException('অন্তত একটি পণ্য যোগ করুন');
    }
    if (items.any((i) => i.qty <= 0)) {
      throw const LedgerException('পণ্যের পরিমাণ শূন্যের বেশি হতে হবে');
    }
    final total = _r(items.fold(0.0, (s, i) => s + i.total));
    paid = _r(paid);
    if (paid < 0) throw const LedgerException('টাকার পরিমাণ সঠিক নয়');
    if (paid > total) {
      throw const LedgerException(
        'পাওয়া টাকা মোট বিলের চেয়ে বেশি হতে পারে না',
      );
    }
    if (total - paid > 0 && customer == null) {
      throw const LedgerException('বাকি রাখতে হলে কাস্টমার বেছে নিন');
    }
    final date = at ?? DateTime.now();
    final txn = Txn(
      id: newId(),
      type: TxnType.sale,
      date: date,
      total: total,
      paid: paid,
      partyId: customer?.id,
      partyName: customer?.name,
      items: List.unmodifiable(items),
      method: method,
      note: note.trim(),
      memoNo: nextMemo,
    );
    final next = _applyStock(
      items,
      sign: -1,
      reason: MoveReason.sale,
      txn: txn,
      note: customer?.name ?? 'নগদ বিক্রি',
    );
    return (next.copyWith(txns: [txn, ...txns], nextMemo: nextMemo + 1), txn);
  }

  /// Records a sale by its amount alone, without listing what was sold:
  /// "Rahim took 200 on credit", or the day's cash sales in one line.
  /// Counts as a sale for cash, dues and reports, and never touches stock.
  (LedgerData, Txn) recordQuickSale({
    Party? customer,
    required double amount,
    required double paid,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) {
    amount = _r(amount);
    paid = _r(paid);
    if (amount <= 0) throw const LedgerException('টাকার পরিমাণ লিখুন');
    if (paid < 0) throw const LedgerException('টাকার পরিমাণ সঠিক নয়');
    if (paid > amount) {
      throw const LedgerException(
        'পাওয়া টাকা মোট বিলের চেয়ে বেশি হতে পারে না',
      );
    }
    if (amount - paid > 0 && customer == null) {
      throw const LedgerException('বাকি রাখতে হলে কাস্টমার বেছে নিন');
    }
    final txn = Txn(
      id: newId(),
      type: TxnType.sale,
      date: at ?? DateTime.now(),
      total: amount,
      paid: paid,
      partyId: customer?.id,
      partyName: customer?.name,
      method: method,
      note: note.trim(),
      memoNo: nextMemo,
    );
    return (copyWith(txns: [txn, ...txns], nextMemo: nextMemo + 1), txn);
  }

  // ---- Purchases -----------------------------------------------------------

  /// Records goods bought from a supplier: stock goes up, [paid] leaves the
  /// cash box and the rest becomes supplier debt. Buy prices are updated.
  (LedgerData, Txn) recordPurchase({
    required Party supplier,
    required List<LineItem> items,
    required double paid,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) {
    if (items.isEmpty) {
      throw const LedgerException('অন্তত একটি পণ্য যোগ করুন');
    }
    if (items.any((i) => i.qty <= 0)) {
      throw const LedgerException('পণ্যের পরিমাণ শূন্যের বেশি হতে হবে');
    }
    final total = _r(items.fold(0.0, (s, i) => s + i.total));
    paid = _r(paid);
    if (paid < 0) throw const LedgerException('টাকার পরিমাণ সঠিক নয়');
    if (paid > total) {
      throw const LedgerException(
        'দেওয়া টাকা চালানের মূল্যের চেয়ে বেশি হতে পারে না',
      );
    }
    final txn = Txn(
      id: newId(),
      type: TxnType.purchase,
      date: at ?? DateTime.now(),
      total: total,
      paid: paid,
      partyId: supplier.id,
      partyName: supplier.name,
      items: List.unmodifiable(items),
      method: method,
      note: note.trim(),
    );
    var next = _applyStock(
      items,
      sign: 1,
      reason: MoveReason.purchase,
      txn: txn,
      note: supplier.name,
    );
    final prices = {for (final i in items) i.productId: i.price};
    next = next.copyWith(
      products: [
        for (final p in next.products)
          prices.containsKey(p.id) && prices[p.id]! > 0
              ? p.copyWith(
                  buyPrice: prices[p.id],
                  supplierId: p.supplierId ?? supplier.id,
                )
              : p,
      ],
      txns: [txn, ...txns],
    );
    return (next, txn);
  }

  LedgerData _applyStock(
    List<LineItem> items, {
    required int sign,
    required MoveReason reason,
    required Txn txn,
    required String note,
  }) {
    final delta = <String, double>{};
    for (final i in items) {
      delta[i.productId] = (delta[i.productId] ?? 0) + i.qty * sign;
    }
    return copyWith(
      products: [
        for (final p in products)
          delta.containsKey(p.id)
              ? p.copyWith(stock: _r(p.stock + delta[p.id]!))
              : p,
      ],
      moves: [
        for (final e in delta.entries)
          if (product(e.key) != null)
            StockMove(
              id: newId(),
              productId: e.key,
              date: txn.date,
              qty: e.value,
              reason: reason,
              note: note,
              txnId: txn.id,
            ),
        ...moves,
      ],
    );
  }

  // ---- Payments ------------------------------------------------------------

  (LedgerData, Txn) recordCustomerPayment({
    required Party customer,
    required double amount,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) => _recordPayment(
    TxnType.customerPayment,
    customer,
    amount,
    method,
    note,
    at,
    overMessage: 'জমার পরিমাণ মোট বাকির চেয়ে বেশি হতে পারে না',
  );

  (LedgerData, Txn) recordSupplierPayment({
    required Party supplier,
    required double amount,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) => _recordPayment(
    TxnType.supplierPayment,
    supplier,
    amount,
    method,
    note,
    at,
    overMessage: 'পরিশোধের পরিমাণ মোট দেনার চেয়ে বেশি হতে পারে না',
  );

  (LedgerData, Txn) _recordPayment(
    TxnType type,
    Party party,
    double amount,
    PayMethod method,
    String note,
    DateTime? at, {
    required String overMessage,
  }) {
    amount = _r(amount);
    if (amount <= 0) throw const LedgerException('টাকার পরিমাণ লিখুন');
    if (amount > partyDue(party.id)) throw LedgerException(overMessage);
    final txn = Txn(
      id: newId(),
      type: type,
      date: at ?? DateTime.now(),
      total: amount,
      paid: amount,
      partyId: party.id,
      partyName: party.name,
      method: method,
      note: note.trim(),
    );
    return (copyWith(txns: [txn, ...txns]), txn);
  }

  LedgerData recordExpense({
    required String category,
    required double amount,
    PayMethod method = PayMethod.cash,
    String note = '',
    DateTime? at,
  }) {
    amount = _r(amount);
    if (amount <= 0) throw const LedgerException('খরচের পরিমাণ লিখুন');
    final txn = Txn(
      id: newId(),
      type: TxnType.expense,
      date: at ?? DateTime.now(),
      total: amount,
      paid: amount,
      method: method,
      note: note.trim(),
      category: category,
    );
    return copyWith(txns: [txn, ...txns]);
  }

  /// Removes an entry and undoes its effect on stock.
  LedgerData deleteTxn(String id) {
    final t = txn(id);
    if (t == null) return this;
    if (t.type == TxnType.customerPayment ||
        t.type == TxnType.supplierPayment) {
      // Removing a payment only raises the due again, always safe.
    } else if (t.partyId != null && partyDue(t.partyId!) - t.dueDelta < 0) {
      throw const LedgerException(
        'এই লেনদেনের পরে টাকা জমা হয়েছে। আগে সেই জমার এন্ট্রি মুছুন।',
      );
    }
    final undo = <String, double>{};
    for (final m in moves) {
      if (m.txnId == id) {
        undo[m.productId] = (undo[m.productId] ?? 0) - m.qty;
      }
    }
    return copyWith(
      txns: txns.where((e) => e.id != id).toList(),
      moves: moves.where((m) => m.txnId != id).toList(),
      products: [
        for (final p in products)
          undo.containsKey(p.id)
              ? p.copyWith(stock: _r(p.stock + undo[p.id]!))
              : p,
      ],
    );
  }

  // ---- Stock ---------------------------------------------------------------

  /// Adds or removes stock outside a sale or purchase.
  LedgerData moveStock({
    required String productId,
    required double delta,
    required MoveReason reason,
    String note = '',
    DateTime? at,
  }) {
    final p = product(productId);
    if (p == null) throw const LedgerException('পণ্য পাওয়া যায়নি');
    if (delta == 0) throw const LedgerException('পরিমাণ লিখুন');
    if (p.stock + delta < 0) {
      throw const LedgerException('দোকানে এত পণ্য নেই');
    }
    return copyWith(
      products: [
        for (final e in products)
          e.id == productId ? e.copyWith(stock: _r(e.stock + delta)) : e,
      ],
      moves: [
        StockMove(
          id: newId(),
          productId: productId,
          date: at ?? DateTime.now(),
          qty: delta,
          reason: reason,
          note: note.trim(),
        ),
        ...moves,
      ],
    );
  }

  /// Creates a product, or updates one with the same id. For a new product
  /// its [Product.stock] is recorded as opening stock.
  LedgerData saveProduct(Product p, {DateTime? at}) {
    if (p.name.trim().isEmpty) throw const LedgerException('পণ্যের নাম লিখুন');
    final clash = products.any(
      (e) =>
          e.id != p.id &&
          e.name.trim().toLowerCase() == p.name.trim().toLowerCase(),
    );
    if (clash) throw const LedgerException('এই নামে আরেকটি পণ্য আগে থেকেই আছে');
    final existing = product(p.id);
    if (existing != null) {
      return copyWith(
        products: [
          for (final e in products)
            e.id == p.id ? p.copyWith(stock: existing.stock) : e,
        ],
      );
    }
    return copyWith(
      products: [...products, p],
      moves: [
        if (p.stock > 0)
          StockMove(
            id: newId(),
            productId: p.id,
            date: at ?? DateTime.now(),
            qty: p.stock,
            reason: MoveReason.opening,
            note: 'শুরুর স্টক',
          ),
        ...moves,
      ],
    );
  }

  LedgerData removeProduct(String id) => copyWith(
    products: products.where((e) => e.id != id).toList(),
    moves: moves.where((m) => m.productId != id).toList(),
  );

  // ---- Customers & suppliers -----------------------------------------------

  LedgerData saveCustomer(Party c, {double openingDue = 0, DateTime? at}) =>
      _saveParty(c, true, openingDue, at);

  LedgerData saveSupplier(Party s, {double openingDue = 0, DateTime? at}) =>
      _saveParty(s, false, openingDue, at);

  LedgerData _saveParty(
    Party p,
    bool isCustomer,
    double openingDue,
    DateTime? at,
  ) {
    if (p.name.trim().isEmpty) throw const LedgerException('নাম লিখুন');
    final list = isCustomer ? customers : suppliers;
    final exists = list.any((e) => e.id == p.id);
    if (p.phone.isNotEmpty &&
        list.any((e) => e.id != p.id && e.phone == p.phone)) {
      throw const LedgerException('এই মোবাইল নম্বরটি আগে থেকেই খাতায় আছে');
    }
    final updated = exists
        ? [for (final e in list) e.id == p.id ? p : e]
        : [...list, p];
    var next = isCustomer
        ? copyWith(customers: updated)
        : copyWith(suppliers: updated);
    if (exists) {
      // Keep the name shown on old entries in step with the rename.
      next = next.copyWith(
        txns: [
          for (final t in txns)
            t.partyId == p.id && t.partyName != p.name
                ? Txn(
                    id: t.id,
                    type: t.type,
                    date: t.date,
                    total: t.total,
                    paid: t.paid,
                    partyId: t.partyId,
                    partyName: p.name,
                    items: t.items,
                    method: t.method,
                    note: t.note,
                    category: t.category,
                    memoNo: t.memoNo,
                  )
                : t,
        ],
      );
    } else if (openingDue > 0) {
      next = next.copyWith(
        txns: [
          Txn(
            id: newId(),
            type: isCustomer
                ? TxnType.customerOpening
                : TxnType.supplierOpening,
            date: at ?? DateTime.now(),
            total: _r(openingDue),
            paid: 0,
            partyId: p.id,
            partyName: p.name,
            note: 'আগের বাকি',
          ),
          ...next.txns,
        ],
      );
    }
    return next;
  }

  LedgerData removeCustomer(String id) {
    if (partyDue(id) != 0) {
      throw const LedgerException('বাকি থাকা অবস্থায় কাস্টমার মোছা যাবে না');
    }
    return copyWith(customers: customers.where((e) => e.id != id).toList());
  }

  LedgerData removeSupplier(String id) {
    if (partyDue(id) != 0) {
      throw const LedgerException('দেনা থাকা অবস্থায় ডিলার মোছা যাবে না');
    }
    return copyWith(
      suppliers: suppliers.where((e) => e.id != id).toList(),
      products: [
        for (final p in products)
          p.supplierId == id ? p.copyWith(clearSupplier: true) : p,
      ],
    );
  }

  // ---- Staff ---------------------------------------------------------------

  LedgerData saveStaff(Staff s) {
    if (s.name.trim().isEmpty) throw const LedgerException('নাম লিখুন');
    final exists = staff.any((e) => e.id == s.id);
    return copyWith(
      staff: exists
          ? [for (final e in staff) e.id == s.id ? s : e]
          : [...staff, s],
    );
  }

  LedgerData removeStaff(String id) =>
      copyWith(staff: staff.where((e) => e.id != id).toList());

  /// Sets the opening cash so the computed drawer balance equals [counted].
  LedgerData reconcileCash(double counted) => copyWith(
    settings: settings.copyWith(
      openingCash: _r(settings.openingCash + counted - cashInHand),
    ),
  );
}
