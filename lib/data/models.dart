/// Plain data models for the shop ledger. All are immutable and JSON-ready.
library;

enum TxnType {
  sale,
  purchase,
  customerPayment,
  supplierPayment,
  expense,
  customerOpening,
  supplierOpening,
}

enum PayMethod { cash, mfs, bank }

enum StockStatus { ok, low, out }

enum MoveReason { opening, purchase, add, sale, adjust }

enum Permission { sell, buy, price, expense, reports, delete }

T _enum<T extends Enum>(List<T> values, Object? name, T fallback) =>
    values.firstWhere((e) => e.name == name, orElse: () => fallback);

double _d(Object? v) => (v as num?)?.toDouble() ?? 0;

class Shop {
  const Shop({
    required this.name,
    required this.owner,
    required this.phone,
    required this.type,
    this.address = '',
  });

  final String name;
  final String owner;
  final String phone;
  final String type;
  final String address;

  Map<String, dynamic> toJson() => {
    'name': name,
    'owner': owner,
    'phone': phone,
    'type': type,
    'address': address,
  };

  factory Shop.fromJson(Map<String, dynamic> j) => Shop(
    name: j['name'] as String? ?? '',
    owner: j['owner'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    type: j['type'] as String? ?? '',
    address: j['address'] as String? ?? '',
  );
}

/// A customer or a supplier. Which one is decided by the list it lives in.
class Party {
  const Party({
    required this.id,
    required this.name,
    this.phone = '',
    this.address = '',
  });

  final String id;
  final String name;
  final String phone;
  final String address;

  Party copyWith({String? name, String? phone, String? address}) => Party(
    id: id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    address: address ?? this.address,
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'address': address,
  };

  factory Party.fromJson(Map<String, dynamic> j) => Party(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    address: j['address'] as String? ?? '',
  );
}

class Product {
  const Product({
    required this.id,
    required this.name,
    required this.unit,
    required this.salePrice,
    required this.buyPrice,
    this.stock = 0,
    this.alertLevel = 0,
    this.supplierId,
  });

  final String id;
  final String name;
  final String unit;
  final double salePrice;
  final double buyPrice;
  final double stock;
  final double alertLevel;
  final String? supplierId;

  StockStatus get status => stock <= 0
      ? StockStatus.out
      : (stock <= alertLevel ? StockStatus.low : StockStatus.ok);

  double get margin => salePrice - buyPrice;
  double get marginPercent => buyPrice > 0 ? margin / buyPrice * 100 : 0;
  double get stockValue => (stock < 0 ? 0 : stock) * buyPrice;

  Product copyWith({
    String? name,
    String? unit,
    double? salePrice,
    double? buyPrice,
    double? stock,
    double? alertLevel,
    String? supplierId,
    bool clearSupplier = false,
  }) => Product(
    id: id,
    name: name ?? this.name,
    unit: unit ?? this.unit,
    salePrice: salePrice ?? this.salePrice,
    buyPrice: buyPrice ?? this.buyPrice,
    stock: stock ?? this.stock,
    alertLevel: alertLevel ?? this.alertLevel,
    supplierId: clearSupplier ? null : (supplierId ?? this.supplierId),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'unit': unit,
    'salePrice': salePrice,
    'buyPrice': buyPrice,
    'stock': stock,
    'alertLevel': alertLevel,
    'supplierId': supplierId,
  };

  factory Product.fromJson(Map<String, dynamic> j) => Product(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    unit: j['unit'] as String? ?? 'পিস',
    salePrice: _d(j['salePrice']),
    buyPrice: _d(j['buyPrice']),
    stock: _d(j['stock']),
    alertLevel: _d(j['alertLevel']),
    supplierId: j['supplierId'] as String?,
  );
}

class LineItem {
  const LineItem({
    required this.productId,
    required this.name,
    required this.unit,
    required this.qty,
    required this.price,
  });

  final String productId;
  final String name;
  final String unit;
  final double qty;
  final double price;

  double get total => qty * price;

  LineItem copyWith({double? qty, double? price}) => LineItem(
    productId: productId,
    name: name,
    unit: unit,
    qty: qty ?? this.qty,
    price: price ?? this.price,
  );

  Map<String, dynamic> toJson() => {
    'productId': productId,
    'name': name,
    'unit': unit,
    'qty': qty,
    'price': price,
  };

  factory LineItem.fromJson(Map<String, dynamic> j) => LineItem(
    productId: j['productId'] as String,
    name: j['name'] as String? ?? '',
    unit: j['unit'] as String? ?? '',
    qty: _d(j['qty']),
    price: _d(j['price']),
  );
}

/// One entry in the ledger.
///
/// * sale / purchase: [total] is the bill, [paid] is what changed hands now.
/// * payments and expenses: [total] == [paid] == the amount.
/// * openings: [total] is the carried-over due, [paid] is 0.
class Txn {
  const Txn({
    required this.id,
    required this.type,
    required this.date,
    required this.total,
    required this.paid,
    this.partyId,
    this.partyName,
    this.items = const [],
    this.method = PayMethod.cash,
    this.note = '',
    this.category,
    this.memoNo,
  });

  final String id;
  final TxnType type;
  final DateTime date;
  final double total;
  final double paid;
  final String? partyId;
  final String? partyName;
  final List<LineItem> items;
  final PayMethod method;
  final String note;
  final String? category;
  final int? memoNo;

  /// Unpaid part of a sale or purchase.
  double get due => total - paid;

  /// Money entering (+) or leaving (-) the shop because of this entry.
  double get cashFlow => switch (type) {
    TxnType.sale || TxnType.customerPayment => paid,
    TxnType.purchase || TxnType.supplierPayment || TxnType.expense => -paid,
    TxnType.customerOpening || TxnType.supplierOpening => 0,
  };

  /// Change to the party's outstanding balance.
  double get dueDelta => switch (type) {
    TxnType.sale || TxnType.purchase => total - paid,
    TxnType.customerOpening || TxnType.supplierOpening => total,
    TxnType.customerPayment || TxnType.supplierPayment => -total,
    TxnType.expense => 0,
  };

  Map<String, dynamic> toJson() => {
    'id': id,
    'type': type.name,
    'date': date.toIso8601String(),
    'total': total,
    'paid': paid,
    'partyId': partyId,
    'partyName': partyName,
    'items': items.map((e) => e.toJson()).toList(),
    'method': method.name,
    'note': note,
    'category': category,
    'memoNo': memoNo,
  };

  factory Txn.fromJson(Map<String, dynamic> j) => Txn(
    id: j['id'] as String,
    type: _enum(TxnType.values, j['type'], TxnType.sale),
    date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
    total: _d(j['total']),
    paid: _d(j['paid']),
    partyId: j['partyId'] as String?,
    partyName: j['partyName'] as String?,
    items: ((j['items'] as List?) ?? const [])
        .map((e) => LineItem.fromJson(Map<String, dynamic>.from(e as Map)))
        .toList(),
    method: _enum(PayMethod.values, j['method'], PayMethod.cash),
    note: j['note'] as String? ?? '',
    category: j['category'] as String?,
    memoNo: (j['memoNo'] as num?)?.toInt(),
  );
}

class StockMove {
  const StockMove({
    required this.id,
    required this.productId,
    required this.date,
    required this.qty,
    required this.reason,
    this.note = '',
    this.txnId,
  });

  final String id;
  final String productId;
  final DateTime date;

  /// Positive for stock coming in, negative for stock going out.
  final double qty;
  final MoveReason reason;
  final String note;
  final String? txnId;

  Map<String, dynamic> toJson() => {
    'id': id,
    'productId': productId,
    'date': date.toIso8601String(),
    'qty': qty,
    'reason': reason.name,
    'note': note,
    'txnId': txnId,
  };

  factory StockMove.fromJson(Map<String, dynamic> j) => StockMove(
    id: j['id'] as String,
    productId: j['productId'] as String,
    date: DateTime.tryParse(j['date'] as String? ?? '') ?? DateTime.now(),
    qty: _d(j['qty']),
    reason: _enum(MoveReason.values, j['reason'], MoveReason.adjust),
    note: j['note'] as String? ?? '',
    txnId: j['txnId'] as String?,
  );
}

class Staff {
  const Staff({
    required this.id,
    required this.name,
    required this.phone,
    required this.permissions,
    this.active = true,
    this.pin,
  });

  final String id;
  final String name;
  final String phone;
  final Set<Permission> permissions;
  final bool active;

  /// Hashed PIN this person opens the app with (see `pin.dart`), or null
  /// when they cannot open it on their own.
  final String? pin;

  Staff copyWith({
    String? name,
    String? phone,
    Set<Permission>? permissions,
    bool? active,
    String? pin,
    bool clearPin = false,
  }) => Staff(
    id: id,
    name: name ?? this.name,
    phone: phone ?? this.phone,
    permissions: permissions ?? this.permissions,
    active: active ?? this.active,
    pin: clearPin ? null : (pin ?? this.pin),
  );

  Map<String, dynamic> toJson() => {
    'id': id,
    'name': name,
    'phone': phone,
    'permissions': permissions.map((e) => e.name).toList(),
    'active': active,
    'pin': pin,
  };

  factory Staff.fromJson(Map<String, dynamic> j) => Staff(
    id: j['id'] as String,
    name: j['name'] as String? ?? '',
    phone: j['phone'] as String? ?? '',
    permissions: ((j['permissions'] as List?) ?? const [])
        .map((e) => _enum(Permission.values, e, Permission.sell))
        .toSet(),
    active: j['active'] as bool? ?? true,
    pin: j['pin'] as String?,
  );
}

class AppSettings {
  const AppSettings({
    this.pin,
    this.receiptFooter = 'ধন্যবাদ, আবার আসবেন।',
    this.receiptShowAddress = true,
    this.receiptShowPhone = true,
    this.openingCash = 0,
    this.lastBackup,
    this.pinFails = 0,
    this.pinLockedUntil,
    this.backupSnoozedUntil,
  });

  /// Hashed owner PIN (see `pin.dart`), or null when the app is not locked.
  final String? pin;
  final String receiptFooter;
  final bool receiptShowAddress;
  final bool receiptShowPhone;

  /// Cash in the drawer that is not explained by ledger entries.
  final double openingCash;

  /// When a backup file was last saved from this phone.
  final DateTime? lastBackup;

  /// Wrong PINs in a row, and until when further tries are refused.
  final int pinFails;
  final DateTime? pinLockedUntil;

  /// The backup reminder stays hidden until this time.
  final DateTime? backupSnoozedUntil;

  AppSettings copyWith({
    String? pin,
    bool clearPin = false,
    String? receiptFooter,
    bool? receiptShowAddress,
    bool? receiptShowPhone,
    double? openingCash,
    DateTime? lastBackup,
    int? pinFails,
    DateTime? pinLockedUntil,
    bool clearPinLock = false,
    DateTime? backupSnoozedUntil,
  }) => AppSettings(
    pin: clearPin ? null : (pin ?? this.pin),
    receiptFooter: receiptFooter ?? this.receiptFooter,
    receiptShowAddress: receiptShowAddress ?? this.receiptShowAddress,
    receiptShowPhone: receiptShowPhone ?? this.receiptShowPhone,
    openingCash: openingCash ?? this.openingCash,
    lastBackup: lastBackup ?? this.lastBackup,
    pinFails: clearPinLock ? 0 : (pinFails ?? this.pinFails),
    pinLockedUntil: clearPinLock
        ? null
        : (pinLockedUntil ?? this.pinLockedUntil),
    backupSnoozedUntil: backupSnoozedUntil ?? this.backupSnoozedUntil,
  );

  Map<String, dynamic> toJson() => {
    'pin': pin,
    'receiptFooter': receiptFooter,
    'receiptShowAddress': receiptShowAddress,
    'receiptShowPhone': receiptShowPhone,
    'openingCash': openingCash,
    'lastBackup': lastBackup?.toIso8601String(),
    'pinFails': pinFails,
    'pinLockedUntil': pinLockedUntil?.toIso8601String(),
    'backupSnoozedUntil': backupSnoozedUntil?.toIso8601String(),
  };

  factory AppSettings.fromJson(Map<String, dynamic> j) => AppSettings(
    pin: j['pin'] as String?,
    receiptFooter: j['receiptFooter'] as String? ?? 'ধন্যবাদ, আবার আসবেন।',
    receiptShowAddress: j['receiptShowAddress'] as bool? ?? true,
    receiptShowPhone: j['receiptShowPhone'] as bool? ?? true,
    openingCash: _d(j['openingCash']),
    lastBackup: DateTime.tryParse(j['lastBackup'] as String? ?? ''),
    pinFails: (j['pinFails'] as num?)?.toInt() ?? 0,
    pinLockedUntil: DateTime.tryParse(j['pinLockedUntil'] as String? ?? ''),
    backupSnoozedUntil: DateTime.tryParse(
      j['backupSnoozedUntil'] as String? ?? '',
    ),
  );
}

/// The whole ledger of one shop.
class LedgerData {
  const LedgerData({
    this.shop,
    this.customers = const [],
    this.suppliers = const [],
    this.products = const [],
    this.txns = const [],
    this.moves = const [],
    this.staff = const [],
    this.settings = const AppSettings(),
    this.nextMemo = 1001,
  });

  final Shop? shop;
  final List<Party> customers;
  final List<Party> suppliers;
  final List<Product> products;

  /// Newest first.
  final List<Txn> txns;

  /// Newest first.
  final List<StockMove> moves;
  final List<Staff> staff;
  final AppSettings settings;
  final int nextMemo;

  LedgerData copyWith({
    Shop? shop,
    List<Party>? customers,
    List<Party>? suppliers,
    List<Product>? products,
    List<Txn>? txns,
    List<StockMove>? moves,
    List<Staff>? staff,
    AppSettings? settings,
    int? nextMemo,
  }) => LedgerData(
    shop: shop ?? this.shop,
    customers: customers ?? this.customers,
    suppliers: suppliers ?? this.suppliers,
    products: products ?? this.products,
    txns: txns ?? this.txns,
    moves: moves ?? this.moves,
    staff: staff ?? this.staff,
    settings: settings ?? this.settings,
    nextMemo: nextMemo ?? this.nextMemo,
  );

  Map<String, dynamic> toJson() => {
    'shop': shop?.toJson(),
    'customers': customers.map((e) => e.toJson()).toList(),
    'suppliers': suppliers.map((e) => e.toJson()).toList(),
    'products': products.map((e) => e.toJson()).toList(),
    'txns': txns.map((e) => e.toJson()).toList(),
    'moves': moves.map((e) => e.toJson()).toList(),
    'staff': staff.map((e) => e.toJson()).toList(),
    'settings': settings.toJson(),
    'nextMemo': nextMemo,
  };

  factory LedgerData.fromJson(Map<String, dynamic> j) {
    List<T> list<T>(String key, T Function(Map<String, dynamic>) f) =>
        ((j[key] as List?) ?? const [])
            .map((e) => f(Map<String, dynamic>.from(e as Map)))
            .toList();
    return LedgerData(
      shop: j['shop'] == null
          ? null
          : Shop.fromJson(Map<String, dynamic>.from(j['shop'] as Map)),
      customers: list('customers', Party.fromJson),
      suppliers: list('suppliers', Party.fromJson),
      products: list('products', Product.fromJson),
      txns: list('txns', Txn.fromJson),
      moves: list('moves', StockMove.fromJson),
      staff: list('staff', Staff.fromJson),
      settings: j['settings'] == null
          ? const AppSettings()
          : AppSettings.fromJson(
              Map<String, dynamic>.from(j['settings'] as Map),
            ),
      nextMemo: (j['nextMemo'] as num?)?.toInt() ?? 1001,
    );
  }
}
