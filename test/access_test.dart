// PIN storage, staff sign-in with their own PIN, permission enforcement
// and backup files.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartdokandar_app/app/app.dart';
import 'package:smartdokandar_app/app/router.dart';
import 'package:smartdokandar_app/data/backup.dart';
import 'package:smartdokandar_app/data/ledger_ops.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/pin.dart';
import 'package:smartdokandar_app/data/providers.dart';
import 'package:smartdokandar_app/data/repositories.dart';
import 'package:smartdokandar_app/data/seed.dart';

const _shop = Shop(
  name: 'টেস্ট স্টোর',
  owner: 'মালিক',
  phone: '01700000000',
  type: 'মুদি',
);

LedgerData _ledger() =>
    withSampleData(
          LedgerData(
            shop: _shop,
            settings: AppSettings(pin: hashPin('1111')),
          ),
        )
        .saveStaff(
          Staff(
            id: 'seller',
            name: 'সেলিম',
            phone: '',
            permissions: const {Permission.sell},
            pin: hashPin('2222'),
          ),
        )
        .saveStaff(
          Staff(
            id: 'off',
            name: 'বন্ধ',
            phone: '',
            permissions: const {...Permission.values},
            pin: hashPin('3333'),
            active: false,
          ),
        );

Future<ProviderContainer> _boot(MemoryLedgerRepository repo) async {
  final c = ProviderContainer(
    overrides: [
      ledgerRepositoryProvider.overrideWithValue(repo),
      authRepositoryProvider.overrideWithValue(
        MemoryAuthRepository('01700000000'),
      ),
    ],
  );
  addTearDown(c.dispose);
  await c.read(bootProvider.future);
  return c;
}

LineItem _line(LedgerData d) {
  final p = d.products.firstWhere((p) => p.id == 'sample-p1');
  return LineItem(
    productId: p.id,
    name: p.name,
    unit: p.unit,
    qty: 1,
    price: p.salePrice,
  );
}

void main() {
  group('PIN storage', () {
    test('the saved form does not contain the PIN and differs each time', () {
      final a = hashPin('4321');
      final b = hashPin('4321');
      expect(a.contains('4321'), isFalse);
      expect(a, isNot(b));
      expect(pinMatches(a, '4321'), isTrue);
      expect(pinMatches(a, '4322'), isFalse);
      expect(pinMatches(null, '4321'), isFalse);
      expect(pinMatches(a, ''), isFalse);
    });

    test(
      'a PIN saved by an older version still opens and is re-saved',
      () async {
        final repo = MemoryLedgerRepository(
          const LedgerData(
            shop: _shop,
            settings: AppSettings(pin: '4321'),
          ),
        );
        final c = await _boot(repo);
        expect(c.read(sessionProvider.notifier).unlock('0000'), isFalse);
        expect(c.read(sessionProvider.notifier).unlock('4321'), isTrue);
        await Future<void>.delayed(Duration.zero);
        final saved = repo.data!.settings.pin!;
        expect(saved, isNot('4321'));
        expect(pinMatches(saved, '4321'), isTrue);
      },
    );
  });

  group('staff access', () {
    test('the owner PIN opens the app as owner', () async {
      final c = await _boot(MemoryLedgerRepository(_ledger()));
      expect(c.read(sessionProvider).unlocked, isFalse);
      expect(c.read(sessionProvider.notifier).unlock('1111'), isTrue);
      expect(c.read(accessProvider).isOwner, isTrue);
    });

    test(
      'a staff PIN opens the app with only that person\'s permissions',
      () async {
        final c = await _boot(MemoryLedgerRepository(_ledger()));
        expect(c.read(sessionProvider.notifier).unlock('2222'), isTrue);
        final access = c.read(accessProvider);
        expect(access.isOwner, isFalse);
        expect(access.staff!.name, 'সেলিম');
        expect(access.can(Permission.sell), isTrue);
        expect(access.can(Permission.delete), isFalse);
      },
    );

    test('a switched-off staff member cannot open the app', () async {
      final c = await _boot(MemoryLedgerRepository(_ledger()));
      expect(c.read(sessionProvider.notifier).unlock('3333'), isFalse);
      expect(c.read(sessionProvider).unlocked, isFalse);
    });

    test('allowed work goes through, everything else is refused', () async {
      final c = await _boot(MemoryLedgerRepository(_ledger()));
      c.read(sessionProvider.notifier).unlock('2222');
      final ledger = c.read(ledgerProvider.notifier);
      final d = c.read(ledgerProvider);
      final denied = throwsA(isA<LedgerException>());

      final sale = await ledger.addSale(items: [_line(d)], paid: 65);
      expect(c.read(ledgerProvider).txn(sale.id), isNotNull);

      await expectLater(ledger.deleteTxn(sale.id), denied);
      await expectLater(
        ledger.addExpense('চা/নাস্তা', 10, PayMethod.cash, ''),
        denied,
      );
      await expectLater(
        ledger.addPurchase(
          supplier: d.suppliers.first,
          items: [_line(d)],
          paid: 0,
        ),
        denied,
      );
      await expectLater(
        ledger.moveStock('sample-p1', 5, MoveReason.add, ''),
        denied,
      );
      await expectLater(
        ledger.saveProduct(d.products.first.copyWith(salePrice: 1)),
        denied,
      );
      await expectLater(ledger.removeCustomer('sample-c3'), denied);
      await expectLater(ledger.reconcileCash(1), denied);
      await expectLater(ledger.updateSettings(const AppSettings()), denied);
      await expectLater(ledger.removeStaff('seller'), denied);
      await expectLater(ledger.clearEntries(), denied);
      await expectLater(ledger.restore(const LedgerData(shop: _shop)), denied);
      // Nothing but the one sale changed.
      expect(c.read(ledgerProvider).txns.length, d.txns.length + 1);
      expect(c.read(ledgerProvider).staff.length, 2);
    });

    test('pages outside the permissions cannot be opened', () {
      final seller = Access.staff(
        Staff(
          id: 's',
          name: 's',
          phone: '',
          permissions: const {Permission.sell},
        ),
      );
      for (final open in [
        '/home',
        '/sale',
        '/stock',
        '/customers/x',
        '/customers/x/payment',
        '/transactions',
        '/help',
      ]) {
        expect(seller.mayOpen(open), isTrue, reason: open);
      }
      for (final shut in [
        '/purchase',
        '/report',
        '/money',
        '/staff',
        '/settings/security',
        '/settings/backup',
        '/settings/shop',
        '/stock/new',
        '/stock/x/edit',
        '/suppliers/x/payment',
      ]) {
        expect(seller.mayOpen(shut), isFalse, reason: shut);
        expect(const Access.owner().mayOpen(shut), isTrue, reason: shut);
        expect(const Access.none().mayOpen(shut), isFalse, reason: shut);
      }
    });

    testWidgets('a staff member sees a refusal page and a trimmed menu', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = ProviderContainer(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(
            MemoryLedgerRepository(_ledger()),
          ),
          authRepositoryProvider.overrideWithValue(
            MemoryAuthRepository('01700000000'),
          ),
        ],
      );
      addTearDown(c.dispose);
      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: c,
          child: const SmartDokandarApp(),
        ),
      );
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextField), '2222');
      await tester.pumpAndSettle();
      expect(find.text('আজকের বিক্রি'), findsOneWidget);

      final router = c.read(routerProvider);
      router.go('/more');
      await tester.pumpAndSettle();
      expect(find.textContaining('সেলিম হিসেবে ঢুকেছেন'), findsOneWidget);
      expect(find.text('কর্মচারী'), findsNothing);
      expect(find.text('ব্যবসার রিপোর্ট'), findsNothing);
      expect(find.text('সব লেনদেন'), findsOneWidget);

      router.go('/settings/backup');
      await tester.pumpAndSettle();
      expect(find.text('এই কাজের অনুমতি নেই'), findsOneWidget);
      router.go('/sale');
      await tester.pumpAndSettle();
      expect(find.text('এই কাজের অনুমতি নেই'), findsNothing);
    });
  });

  group('backup files', () {
    test('a backup restores the ledger exactly', () {
      final data = _ledger();
      final back = decodeBackup(encodeBackup(data, now: DateTime(2026, 12, 2)));
      expect(back.savedAt, DateTime(2026, 12, 2));
      expect(back.ledger.toJson(), data.toJson());
      expect(
        backupFileName(DateTime(2026, 3, 9)),
        'smartdokandar-2026-03-09.json',
      );
    });

    test('files that are not backups are refused', () {
      for (final bad in [
        '',
        'hello',
        '[]',
        '{}',
        '{"format":"other","ledger":{}}',
        '{"format":"smartdokandar-backup","ledger":{}}',
        '{"format":"smartdokandar-backup","ledger":{"shop":{"name":1}}}',
      ]) {
        expect(
          () => decodeBackup(bad),
          throwsA(isA<BackupUnreadable>()),
          reason: bad,
        );
      }
    });

    test('the owner can restore a backup over the current ledger', () async {
      final repo = MemoryLedgerRepository(const LedgerData(shop: _shop));
      final c = await _boot(repo);
      final backup = decodeBackup(encodeBackup(_ledger())).ledger;
      await c.read(ledgerProvider.notifier).restore(backup);
      expect(c.read(ledgerProvider).products.length, backup.products.length);
      expect(repo.data!.txns.length, backup.txns.length);
    });
  });
}
