/// Riverpod wiring: repositories, startup loading, session and ledger state.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'ledger_ops.dart';
import 'models.dart';
import 'pin.dart';
import 'repositories.dart';
import 'seed.dart';
import 'sqlite_repository.dart';

final ledgerRepositoryProvider = Provider<LedgerRepository>(
  (ref) => SqliteLedgerRepository(legacy: LocalLedgerRepository()),
);

final authRepositoryProvider = Provider<AuthRepository>(
  (ref) => DemoAuthRepository(),
);

class BootData {
  const BootData({required this.ledger, required this.phone});
  final LedgerData ledger;
  final String? phone;
}

/// Reads everything the app needs before the first screen can be chosen.
final bootProvider = FutureProvider<BootData>((ref) async {
  final ledger = await ref.watch(ledgerRepositoryProvider).load();
  final phone = await ref.watch(authRepositoryProvider).currentPhone();
  return BootData(ledger: ledger ?? const LedgerData(), phone: phone);
}, retry: (_, _) => null);

class Session {
  const Session({this.phone, this.unlocked = false, this.staffId});
  final String? phone;

  /// True once the PIN was entered (or a fresh OTP sign-in happened).
  final bool unlocked;

  /// Set when a staff member opened the app with their own PIN; null means
  /// the owner is using it.
  final String? staffId;
  bool get signedIn => phone != null;
}

class SessionNotifier extends Notifier<Session> {
  @override
  Session build() {
    final boot = ref.watch(bootProvider).requireValue;
    // Nothing to unlock when no PIN was set at launch.
    return Session(
      phone: boot.phone,
      unlocked: boot.ledger.settings.pin == null,
    );
  }

  Future<OtpChallenge> requestOtp(String phone) =>
      ref.read(authRepositoryProvider).requestOtp(phone);

  Future<void> verifyOtp(String phone, String code) async {
    await ref.read(authRepositoryProvider).verifyOtp(phone, code);
    state = Session(phone: phone, unlocked: true);
  }

  /// Wrong PINs allowed before a wait begins.
  static const freeTries = 5;

  /// The wait after [fails] wrong PINs in a row: 30 seconds after the fifth,
  /// doubling each time, at most 15 minutes.
  static Duration waitAfter(int fails) {
    if (fails < freeTries) return Duration.zero;
    final steps = (fails - freeTries).clamp(0, 5);
    final seconds = 30 * (1 << steps);
    return Duration(seconds: seconds > 900 ? 900 : seconds);
  }

  /// How long until another PIN may be tried; zero when one may be tried now.
  Duration lockWait({DateTime? now}) {
    final until = ref.read(ledgerProvider).settings.pinLockedUntil;
    if (until == null) return Duration.zero;
    final left = until.difference(now ?? DateTime.now());
    return left.isNegative ? Duration.zero : left;
  }

  /// Opens the app for the owner or for the staff member whose PIN this is.
  /// Wrong PINs are counted, and after [freeTries] of them every further try
  /// is refused until a growing wait has passed.
  bool unlock(String pin, {DateTime? now}) {
    final at = now ?? DateTime.now();
    if (lockWait(now: at) > Duration.zero) return false;
    final ledger = ref.read(ledgerProvider);
    final settings = ledger.settings;
    final notifier = ref.read(ledgerProvider.notifier);
    final stored = settings.pin;

    String? staffId;
    var ok = pinMatches(stored, pin);
    if (!ok) {
      for (final s in ledger.staff) {
        if (s.active && pinMatches(s.pin, pin)) {
          staffId = s.id;
          ok = true;
          break;
        }
      }
    }
    if (!ok) {
      final fails = settings.pinFails + 1;
      final wait = waitAfter(fails);
      notifier.updateSettings(
        settings.copyWith(
          pinFails: fails,
          pinLockedUntil: wait == Duration.zero ? null : at.add(wait),
        ),
      );
      return false;
    }
    // Written before the session changes hands, while this is still the
    // owner's session as far as the ledger is concerned.
    final legacy = staffId == null && isLegacyPin(stored!);
    if (settings.pinFails > 0 || settings.pinLockedUntil != null || legacy) {
      notifier.updateSettings(
        settings.copyWith(
          clearPinLock: true,
          // Saved by an older version as typed; keep only the hashed form.
          pin: legacy ? hashPin(pin) : null,
        ),
      );
    }
    state = Session(phone: state.phone, unlocked: true, staffId: staffId);
    return true;
  }

  /// Asks for the PIN again, e.g. after the app sat in the background or
  /// when the phone is handed to someone else.
  void lock() {
    if (state.signedIn && ref.read(ledgerProvider).settings.pin != null) {
      state = Session(phone: state.phone);
    }
  }

  Future<void> signOut() async {
    await ref.read(authRepositoryProvider).signOut();
    state = const Session();
  }
}

final sessionProvider = NotifierProvider<SessionNotifier, Session>(
  SessionNotifier.new,
);

/// Who is using the app right now and what they may do.
class Access {
  const Access.owner() : staff = null, isOwner = true;
  const Access.staff(Staff this.staff) : isOwner = false;
  const Access.none() : staff = null, isOwner = false;

  final Staff? staff;
  final bool isOwner;

  bool can(Permission p) =>
      isOwner || (staff?.permissions.contains(p) ?? false);

  /// Whether the page at [location] may be opened.
  bool mayOpen(String location) {
    if (isOwner) return true;
    final path = Uri.parse(location).path;
    if (path.startsWith('/settings') || path == '/staff') return false;
    if (path == '/report' || path == '/money') return can(Permission.reports);
    if (path == '/sale') return can(Permission.sell);
    if (path == '/purchase') return can(Permission.buy);
    if (path == '/stock/new') {
      return can(Permission.buy) || can(Permission.price);
    }
    if (path.startsWith('/stock/') && path.endsWith('/edit')) {
      return can(Permission.price);
    }
    if (path.startsWith('/customers/') && path.endsWith('/payment')) {
      return can(Permission.sell);
    }
    if (path.startsWith('/suppliers/') && path.endsWith('/payment')) {
      return can(Permission.buy);
    }
    return true;
  }
}

/// Works out who is using the app from the session and the staff list.
Access accessFor(String? staffId, List<Staff> staff) {
  if (staffId == null) return const Access.owner();
  for (final s in staff) {
    if (s.id == staffId && s.active) return Access.staff(s);
  }
  // The person was removed or switched off while using the app.
  return const Access.none();
}

final accessProvider = Provider<Access>(
  (ref) => accessFor(
    ref.watch(sessionProvider.select((s) => s.staffId)),
    ref.watch(ledgerProvider.select((d) => d.staff)),
  ),
);

/// True when the last attempt to write the ledger to the device failed.
class SaveFailedNotifier extends Notifier<bool> {
  @override
  bool build() => false;
  void set(bool v) => state = v;
}

final saveFailedProvider = NotifierProvider<SaveFailedNotifier, bool>(
  SaveFailedNotifier.new,
);

/// Holds the ledger, applies the rules in `ledger_ops.dart` and persists
/// every change. Methods throw [LedgerException] when a rule is broken.
class LedgerNotifier extends Notifier<LedgerData> {
  @override
  LedgerData build() => ref.watch(bootProvider).requireValue.ledger;

  Future<void> _commit(LedgerData next) async {
    state = next;
    try {
      await ref.read(ledgerRepositoryProvider).save(next);
      ref.read(saveFailedProvider.notifier).set(false);
    } catch (_) {
      ref.read(saveFailedProvider.notifier).set(true);
    }
  }

  /// Throws unless the person using the app holds [p]. With no [p] the
  /// action is reserved for the owner.
  void _need([Permission? p, Permission? or]) {
    // Not through accessProvider: that provider itself watches this ledger.
    final access = accessFor(ref.read(sessionProvider).staffId, state.staff);
    if (access.isOwner) return;
    if (p != null && (access.can(p) || (or != null && access.can(or)))) return;
    throw const LedgerException('এই কাজের অনুমতি আপনার নেই। মালিককে বলুন।');
  }

  /// Checks the permission, applies [change] and saves the result.
  Future<void> _apply(
    LedgerData Function() change, [
    Permission? p,
    Permission? or,
  ]) async {
    _need(p, or);
    await _commit(change());
  }

  /// Writes the current ledger again after a failed save.
  Future<void> retrySave() => _commit(state);

  Future<void> setupShop(Shop shop, {bool sampleData = false}) => _apply(
    () => sampleData
        ? withSampleData(state.copyWith(shop: shop))
        : state.copyWith(shop: shop),
  );

  Future<void> updateShop(Shop shop) =>
      _apply(() => state.copyWith(shop: shop));

  Future<void> updateSettings(AppSettings s) =>
      _apply(() => state.copyWith(settings: s));

  Future<Txn> addSale({
    Party? customer,
    required List<LineItem> items,
    required double paid,
    PayMethod method = PayMethod.cash,
  }) async {
    _need(Permission.sell);
    final (next, txn) = state.recordSale(
      customer: customer,
      items: items,
      paid: paid,
      method: method,
    );
    await _commit(next);
    return txn;
  }

  /// A sale written by its amount alone; see [LedgerOps.recordQuickSale].
  Future<Txn> addQuickSale({
    Party? customer,
    required double amount,
    required double paid,
    PayMethod method = PayMethod.cash,
    String note = '',
  }) async {
    _need(Permission.sell);
    final (next, txn) = state.recordQuickSale(
      customer: customer,
      amount: amount,
      paid: paid,
      method: method,
      note: note,
    );
    await _commit(next);
    return txn;
  }

  Future<Txn> addPurchase({
    required Party supplier,
    required List<LineItem> items,
    required double paid,
    PayMethod method = PayMethod.cash,
    String note = '',
  }) async {
    _need(Permission.buy);
    final (next, txn) = state.recordPurchase(
      supplier: supplier,
      items: items,
      paid: paid,
      method: method,
      note: note,
    );
    await _commit(next);
    return txn;
  }

  Future<Txn> addCustomerPayment(
    Party customer,
    double amount,
    PayMethod method,
    String note,
  ) async {
    _need(Permission.sell);
    final (next, txn) = state.recordCustomerPayment(
      customer: customer,
      amount: amount,
      method: method,
      note: note,
    );
    await _commit(next);
    return txn;
  }

  Future<Txn> addSupplierPayment(
    Party supplier,
    double amount,
    PayMethod method,
    String note,
  ) async {
    _need(Permission.buy);
    final (next, txn) = state.recordSupplierPayment(
      supplier: supplier,
      amount: amount,
      method: method,
      note: note,
    );
    await _commit(next);
    return txn;
  }

  Future<void> addExpense(
    String category,
    double amount,
    PayMethod method,
    String note,
  ) => _apply(
    () => state.recordExpense(
      category: category,
      amount: amount,
      method: method,
      note: note,
    ),
    Permission.expense,
  );

  Future<void> deleteTxn(String id) =>
      _apply(() => state.deleteTxn(id), Permission.delete);

  Future<void> moveStock(
    String productId,
    double delta,
    MoveReason reason,
    String note,
  ) => _apply(
    () => state.moveStock(
      productId: productId,
      delta: delta,
      reason: reason,
      note: note,
    ),
    Permission.buy,
  );

  /// Adding a new item needs the buying or the pricing permission; changing
  /// an existing one (and so its prices) needs the pricing permission.
  Future<void> saveProduct(Product p) {
    final exists = state.products.any((e) => e.id == p.id);
    return _apply(
      () => state.saveProduct(p),
      Permission.price,
      exists ? null : Permission.buy,
    );
  }

  Future<void> removeProduct(String id) =>
      _apply(() => state.removeProduct(id), Permission.delete);

  Future<void> saveCustomer(Party c, {double openingDue = 0}) => _apply(
    () => state.saveCustomer(c, openingDue: openingDue),
    Permission.sell,
  );
  Future<void> removeCustomer(String id) =>
      _apply(() => state.removeCustomer(id), Permission.delete);

  Future<void> saveSupplier(Party s, {double openingDue = 0}) => _apply(
    () => state.saveSupplier(s, openingDue: openingDue),
    Permission.buy,
  );
  Future<void> removeSupplier(String id) =>
      _apply(() => state.removeSupplier(id), Permission.delete);

  Future<void> saveStaff(Staff s) => _apply(() => state.saveStaff(s));
  Future<void> removeStaff(String id) => _apply(() => state.removeStaff(id));

  Future<void> reconcileCash(double counted) =>
      _apply(() => state.reconcileCash(counted));

  Future<void> addSampleData() async {
    _need();
    // Adding the sample twice would double every sample entry.
    if (state.products.any((p) => p.id.startsWith('sample-')) ||
        state.customers.any((c) => c.id.startsWith('sample-'))) {
      return;
    }
    await _commit(withSampleData(state));
  }

  /// Deletes every entry but keeps the shop profile and settings.
  Future<void> clearEntries() => _apply(
    () => LedgerData(
      shop: state.shop,
      settings: state.settings.copyWith(openingCash: 0),
    ),
  );

  /// Replaces the whole ledger with one read from a backup file.
  Future<void> restore(LedgerData backup) => _apply(() => backup);
}

final ledgerProvider = NotifierProvider<LedgerNotifier, LedgerData>(
  LedgerNotifier.new,
);
