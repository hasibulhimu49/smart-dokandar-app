// Lock-screen wait after wrong PINs, Bangla time of day, quick entry
// without goods, and what staff see for their role.
import 'dart:io';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartdokandar_app/app/app.dart';
import 'package:smartdokandar_app/app/router.dart';
import 'package:smartdokandar_app/core/format.dart';
import 'package:smartdokandar_app/core/labels.dart';
import 'package:smartdokandar_app/core/support.dart';
import 'package:smartdokandar_app/data/backup.dart';
import 'package:smartdokandar_app/data/error_log.dart';
import 'package:smartdokandar_app/data/ledger_ops.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/pin.dart';
import 'package:smartdokandar_app/data/providers.dart';
import 'package:smartdokandar_app/data/repositories.dart';
import 'package:smartdokandar_app/data/seed.dart';
import 'package:smartdokandar_app/features/home/alerts.dart';
import 'package:smartdokandar_app/features/money/txn_detail_screen.dart';
import 'package:smartdokandar_app/features/reports/report.dart';

const _shop = Shop(
  name: 'টেস্ট স্টোর',
  owner: 'মালিক',
  phone: '01700000000',
  type: 'মুদি',
);

Staff _staff(String id, String pin, Set<Permission> permissions) => Staff(
  id: id,
  name: id,
  phone: '',
  permissions: permissions,
  pin: hashPin(pin),
);

/// Owner PIN 1111; seller 2222, buyer 3333, manager 4444.
LedgerData _ledger() =>
    withSampleData(
          LedgerData(
            shop: _shop,
            settings: AppSettings(pin: hashPin('1111')),
          ),
        )
        .saveStaff(_staff('seller', '2222', const {Permission.sell}))
        .saveStaff(_staff('buyer', '3333', const {Permission.buy}))
        .saveStaff(_staff('manager', '4444', {...Permission.values}));

ProviderContainer _container(MemoryLedgerRepository repo) {
  final c = ProviderContainer(
    overrides: [
      ledgerRepositoryProvider.overrideWithValue(repo),
      authRepositoryProvider.overrideWithValue(
        MemoryAuthRepository('01700000000'),
      ),
    ],
  );
  addTearDown(c.dispose);
  return c;
}

Future<ProviderContainer> _boot(MemoryLedgerRepository repo) async {
  final c = _container(repo);
  await c.read(bootProvider.future);
  return c;
}

Future<ProviderContainer> _app(
  WidgetTester tester,
  LedgerData ledger, {
  String? pin,
}) async {
  tester.view.physicalSize = const Size(390, 844);
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final c = _container(MemoryLedgerRepository(ledger));
  await tester.pumpWidget(
    UncontrolledProviderScope(container: c, child: const SmartDokandarApp()),
  );
  await tester.pumpAndSettle();
  if (pin != null) {
    await tester.enterText(find.byType(TextField), pin);
    await tester.pumpAndSettle();
    expect(find.text('আজকের বিক্রি'), findsOneWidget);
  }
  return c;
}

Future<void> _go(WidgetTester tester, ProviderContainer c, String route) async {
  c.read(routerProvider).go(route);
  await tester.pumpAndSettle();
}

void main() {
  group('wrong PINs', () {
    test('the wait starts after five and grows to fifteen minutes', () {
      Duration w(int fails) => SessionNotifier.waitAfter(fails);
      expect(w(0), Duration.zero);
      expect(w(4), Duration.zero);
      expect(w(5), const Duration(seconds: 30));
      expect(w(6), const Duration(seconds: 60));
      expect(w(7), const Duration(seconds: 120));
      expect(w(9), const Duration(seconds: 480));
      expect(w(10), const Duration(minutes: 15));
      expect(w(500), const Duration(minutes: 15));
    });

    test('five wrong PINs shut out even the right one until the wait '
        'ends, then the count starts over', () async {
      final repo = MemoryLedgerRepository(_ledger());
      final c = await _boot(repo);
      final session = c.read(sessionProvider.notifier);
      final t0 = DateTime(2026, 12, 2, 10);

      for (var i = 0; i < 4; i++) {
        expect(session.unlock('0000', now: t0), isFalse);
      }
      expect(session.lockWait(now: t0), Duration.zero);
      expect(session.unlock('0000', now: t0), isFalse);
      expect(session.lockWait(now: t0), const Duration(seconds: 30));

      // Right PINs are refused while waiting, and refusals are not counted.
      final during = t0.add(const Duration(seconds: 10));
      expect(session.unlock('1111', now: during), isFalse);
      expect(session.unlock('2222', now: during), isFalse);
      expect(c.read(sessionProvider).unlocked, isFalse);
      expect(c.read(ledgerProvider).settings.pinFails, 5);

      // A sixth wrong PIN after the wait doubles it.
      final t1 = t0.add(const Duration(seconds: 31));
      expect(session.unlock('0000', now: t1), isFalse);
      expect(session.lockWait(now: t1), const Duration(seconds: 60));

      final t2 = t1.add(const Duration(seconds: 61));
      expect(session.unlock('1111', now: t2), isTrue);
      expect(c.read(sessionProvider).unlocked, isTrue);
      final s = c.read(ledgerProvider).settings;
      expect(s.pinFails, 0);
      expect(s.pinLockedUntil, isNull);
      expect(pinMatches(s.pin, '1111'), isTrue);
    });

    test('closing and reopening the app does not clear the wait', () async {
      final repo = MemoryLedgerRepository(_ledger());
      final first = await _boot(repo);
      final t0 = DateTime(2026, 12, 2, 10);
      for (var i = 0; i < 5; i++) {
        first.read(sessionProvider.notifier).unlock('0000', now: t0);
      }
      await Future<void>.delayed(Duration.zero);
      expect(repo.data!.settings.pinFails, 5);

      final again = await _boot(
        MemoryLedgerRepository(LedgerData.fromJson(repo.data!.toJson())),
      );
      final session = again.read(sessionProvider.notifier);
      expect(session.lockWait(now: t0), const Duration(seconds: 30));
      expect(session.unlock('1111', now: t0), isFalse);
    });

    test('a staff member unlocking also clears the count', () async {
      final c = await _boot(MemoryLedgerRepository(_ledger()));
      final session = c.read(sessionProvider.notifier);
      session.unlock('0000');
      session.unlock('0000');
      expect(c.read(ledgerProvider).settings.pinFails, 2);
      expect(session.unlock('2222'), isTrue);
      expect(c.read(sessionProvider).staffId, 'seller');
      expect(c.read(ledgerProvider).settings.pinFails, 0);
    });

    testWidgets('the lock screen says how long to wait and stops typing', (
      tester,
    ) async {
      await _app(tester, _ledger());
      for (var i = 0; i < 5; i++) {
        await tester.enterText(find.byType(TextField), '0000');
        await tester.pump();
      }
      expect(find.textContaining('অনেকবার ভুল পিন'), findsOneWidget);
      expect(find.textContaining('সেকেন্ড পর'), findsOneWidget);
      expect(tester.widget<TextField>(find.byType(TextField)).enabled, isFalse);
      // Take the screen down so its countdown timer stops.
      await tester.pumpWidget(const SizedBox());
    });
  });

  group('small corrections', () {
    test('times name the part of the day in Bangla', () {
      String at(int h, int m) => bnTime(DateTime(2026, 12, 2, h, m));
      expect(at(0, 5), 'রাত ১২:০৫');
      expect(at(5, 0), 'ভোর ৫:০০');
      expect(at(10, 30), 'সকাল ১০:৩০');
      expect(at(12, 0), 'দুপুর ১২:০০');
      expect(at(16, 45), 'বিকাল ৪:৪৫');
      expect(at(18, 10), 'সন্ধ্যা ৬:১০');
      expect(at(20, 15), 'রাত ৮:১৫');
      expect(at(13, 0).contains('PM'), isFalse);
    });

    test('a backup file carries the day it was made', () {
      final made = DateTime(2026, 12, 2, 9, 30);
      final d = _ledger();
      final file = decodeBackup(
        encodeBackup(
          d.copyWith(settings: d.settings.copyWith(lastBackup: made)),
          now: made,
        ),
      );
      expect(file.ledger.settings.lastBackup, made);
    });
  });

  group('quick entry', () {
    final d0 = _ledger();
    final rahim = d0.customers.firstWhere((c) => c.id == 'sample-c1');

    test('credit by amount raises the due and touches nothing else', () {
      final (d, t) = d0.recordQuickSale(
        customer: rahim,
        amount: 200,
        paid: 0,
        note: 'চাল-ডাল',
      );
      expect(d.partyDue(rahim.id), d0.partyDue(rahim.id) + 200);
      expect(d.cashInHand, d0.cashInHand);
      expect(d.moves.length, d0.moves.length);
      for (final p in d0.products) {
        expect(d.product(p.id)!.stock, p.stock);
      }
      expect(t.type, TxnType.sale);
      expect(t.items, isEmpty);
      expect(t.isQuickSale, isTrue);
      expect(t.memoNo, d0.nextMemo);
      expect(d.nextMemo, d0.nextMemo + 1);
      expect(t.summary, 'চাল-ডাল');
      expect(d.txnsOn(t.date).salesTotal, d0.txnsOn(t.date).salesTotal + 200);
    });

    test('cash by amount fills the cash box without a customer', () {
      final (d, t) = d0.recordQuickSale(amount: 3500, paid: 3500);
      expect(d.cashInHand, d0.cashInHand + 3500);
      expect(d.totalCustomerDue, d0.totalCustomerDue);
      expect(t.partyId, isNull);
      expect(t.summary, 'পণ্যের তালিকা ছাড়া');
    });

    test('part payment splits between cash and due', () {
      final (d, _) = d0.recordQuickSale(
        customer: rahim,
        amount: 500,
        paid: 150,
      );
      expect(d.cashInHand, d0.cashInHand + 150);
      expect(d.partyDue(rahim.id), d0.partyDue(rahim.id) + 350);
    });

    test('the same rules as an itemised sale apply', () {
      expect(
        () => d0.recordQuickSale(amount: 200, paid: 0),
        throwsA(isA<LedgerException>()),
      );
      expect(
        () => d0.recordQuickSale(customer: rahim, amount: 200, paid: 201),
        throwsA(isA<LedgerException>()),
      );
      expect(
        () => d0.recordQuickSale(customer: rahim, amount: 0, paid: 0),
        throwsA(isA<LedgerException>()),
      );
      expect(
        () => d0.recordQuickSale(customer: rahim, amount: 100, paid: -1),
        throwsA(isA<LedgerException>()),
      );
    });

    test('deleting it puts the due and the cash back', () {
      final (d, t) = d0.recordQuickSale(
        customer: rahim,
        amount: 500,
        paid: 150,
      );
      final back = d.deleteTxn(t.id);
      expect(back.partyDue(rahim.id), d0.partyDue(rahim.id));
      expect(back.cashInHand, d0.cashInHand);
      expect(back.txns.length, d0.txns.length);
    });

    test('the report counts it as a sale and says it has no item detail', () {
      final day = DateTime(2031, 5, 5, 11);
      final from = DateTime(2031, 5, 5);
      final to = DateTime(2031, 5, 6);
      final before = buildReport(d0, from, to);
      final (d, _) = d0.recordQuickSale(
        customer: rahim,
        amount: 800,
        paid: 300,
        at: day,
      );
      final r = buildReport(d, from, to);
      expect(r.sales, before.sales + 800);
      expect(r.saleCount, before.saleCount + 1);
      expect(r.creditGiven, before.creditGiven + 500);
      expect(r.quickCount, 1);
      expect(r.quickSales, 800);
      expect(r.top.length, before.top.length);
    });

    test('its receipt shows the bill, what was paid and what is due', () {
      final (d, t) = d0.recordQuickSale(
        customer: rahim,
        amount: 500,
        paid: 150,
        note: 'চাল-ডাল',
      );
      final text = receiptText(d, t);
      expect(text, contains('মোট বিল: ${taka(500)}'));
      expect(text, contains('নগদ: ${taka(150)}'));
      expect(text, contains('বাকি: ${taka(350)}'));
      expect(text, contains('চাল-ডাল'));
      expect(text, contains(rahim.name));
    });

    test('staff without the selling permission are refused', () async {
      final c = await _boot(MemoryLedgerRepository(_ledger()));
      expect(c.read(sessionProvider.notifier).unlock('3333'), isTrue);
      final ledger = c.read(ledgerProvider.notifier);
      await expectLater(
        ledger.addQuickSale(amount: 100, paid: 100),
        throwsA(isA<LedgerException>()),
      );
      c.read(sessionProvider.notifier).lock();
      expect(c.read(sessionProvider.notifier).unlock('2222'), isTrue);
      final t = await ledger.addQuickSale(amount: 100, paid: 100);
      expect(c.read(ledgerProvider).txn(t.id), isNotNull);
    });

    testWidgets('from the home screen: amount, save, and it is in the list', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '1111');
      final before = c.read(ledgerProvider);
      await tester.tap(find.textContaining('দ্রুত লিখুন'));
      await tester.pumpAndSettle();
      expect(find.text('দ্রুত হিসাব লিখুন'), findsOneWidget);
      await tester.enterText(find.byType(TextFormField).first, '250');
      await tester.ensureVisible(find.text('খাতায় লিখুন'));
      await tester.tap(find.text('খাতায় লিখুন'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      expect(find.text('দ্রুত হিসাব লিখুন'), findsNothing);
      final after = c.read(ledgerProvider);
      expect(after.txns.length, before.txns.length + 1);
      expect(after.txns.first.isQuickSale, isTrue);
      expect(after.cashInHand, before.cashInHand + 250);
    });

    testWidgets('credit needs a customer before it can be saved', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '1111');
      final before = c.read(ledgerProvider).txns.length;
      await tester.tap(find.textContaining('দ্রুত লিখুন'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '250');
      await tester.tap(find.text('পুরোটাই বাকি'));
      await tester.pumpAndSettle();
      expect(find.textContaining('বাকি লিখতে উপরে কাস্টমার'), findsOneWidget);
      await tester.ensureVisible(find.text('খাতায় লিখুন'));
      await tester.tap(find.text('খাতায় লিখুন'));
      await tester.pumpAndSettle();
      expect(find.text('দ্রুত হিসাব লিখুন'), findsOneWidget);
      expect(c.read(ledgerProvider).txns.length, before);
    });

    testWidgets('from a customer\'s khata it is credit for that customer', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '1111');
      final before = c.read(ledgerProvider).partyDue('sample-c1');
      await _go(tester, c, '/customers/sample-c1');
      await tester.tap(find.textContaining('দ্রুত বাকি লিখুন'));
      await tester.pumpAndSettle();
      await tester.enterText(find.byType(TextFormField).first, '120');
      await tester.ensureVisible(find.text('খাতায় লিখুন'));
      await tester.tap(find.text('খাতায় লিখুন'));
      await tester.pumpAndSettle();
      expect(tester.takeException(), isNull);
      final after = c.read(ledgerProvider);
      expect(after.partyDue('sample-c1'), before + 120);
      expect(after.txns.first.partyId, 'sample-c1');

      // Its receipt opens like any other sale's.
      await _go(tester, c, '/transactions/${after.txns.first.id}');
      expect(tester.takeException(), isNull);
      expect(find.text('বাকি রইল'), findsOneWidget);
    });
  });

  group('staff view', () {
    test('supplier debts can be left out of the alerts', () {
      final d = _ledger();
      final all = buildAlerts(d);
      final trimmed = buildAlerts(d, supplierDebts: false);
      bool supplier(ShopAlert a) => a.route.startsWith('/suppliers/');
      expect(all.where(supplier), isNotEmpty);
      expect(trimmed.where(supplier), isEmpty);
      expect(trimmed.length, all.length - all.where(supplier).length);
    });

    testWidgets('a seller sees selling and none of the shop\'s accounts', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '2222');
      expect(find.text('আজকের বিক্রি'), findsOneWidget);
      expect(find.text('ক্যাশে জমা'), findsNothing);
      expect(find.text('আজকের বাকি'), findsNothing);
      expect(find.text('ডিলারকে দিতে হবে'), findsNothing);
      expect(find.text('বিক্রি করি'), findsOneWidget);
      expect(find.textContaining('দ্রুত লিখুন'), findsOneWidget);
      expect(find.text('পণ্য কিনি'), findsNothing);
      expect(find.textContaining('দিতে হবে'), findsNothing);

      await _go(tester, c, '/stock');
      expect(find.text('নতুন পণ্য'), findsNothing);
      expect(find.text('মোট মূল্য'), findsNothing);
      expect(find.byTooltip('স্টক তুলুন'), findsNothing);
      await _go(tester, c, '/stock/sample-p1');
      expect(find.byTooltip('তথ্য বদলান'), findsNothing);
      expect(find.text('সমন্বয়'), findsNothing);

      await _go(tester, c, '/customers');
      expect(find.text('নতুন কাস্টমার'), findsOneWidget);
      expect(find.text('মোট বাকি পাওনা'), findsNothing);
      await _go(tester, c, '/customers/sample-c1');
      expect(find.text('বিক্রি করি'), findsOneWidget);
      expect(find.textContaining('দ্রুত বাকি লিখুন'), findsOneWidget);

      await _go(tester, c, '/suppliers');
      expect(find.text('নতুন ডিলার'), findsNothing);
      expect(find.text('মোট দিতে হবে'), findsNothing);
      await _go(tester, c, '/suppliers/sample-s1');
      expect(find.text('পণ্য কিনেছি'), findsNothing);
      expect(find.text('টাকা দিয়েছি'), findsNothing);

      await _go(tester, c, '/expenses');
      expect(find.text('খরচ লিখুন'), findsNothing);
      await _go(tester, c, '/more');
      expect(find.text('মোট বাকি পাওনা'), findsNothing);

      final t = c.read(ledgerProvider).txns.first;
      await _go(tester, c, '/transactions/${t.id}');
      expect(find.byType(PopupMenuButton<String>), findsNothing);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a buyer sees buying and stock work, not selling', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '3333');
      expect(find.text('পণ্য কিনি'), findsOneWidget);
      expect(find.text('বিক্রি করি'), findsNothing);
      expect(find.textContaining('দ্রুত লিখুন'), findsNothing);
      expect(find.text('ক্যাশে জমা'), findsNothing);

      await _go(tester, c, '/stock');
      expect(find.text('নতুন পণ্য'), findsOneWidget);
      await _go(tester, c, '/stock/sample-p1');
      expect(find.text('স্টক তুলুন'), findsOneWidget);
      await _go(tester, c, '/customers/sample-c1');
      expect(find.text('বিক্রি করি'), findsNothing);
      expect(find.text('টাকা পেয়েছি'), findsNothing);
      await _go(tester, c, '/suppliers/sample-s1');
      expect(find.text('পণ্য কিনেছি'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('a manager with every permission sees what the owner sees', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '4444');
      expect(find.text('ক্যাশে জমা'), findsOneWidget);
      expect(find.text('আজকের বাকি'), findsOneWidget);
      expect(find.text('বিক্রি করি'), findsOneWidget);
      expect(find.text('পণ্য কিনি'), findsOneWidget);
      await _go(tester, c, '/expenses');
      expect(find.text('খরচ লিখুন'), findsWidgets);
      final t = c.read(ledgerProvider).txns.first;
      await _go(tester, c, '/transactions/${t.id}');
      expect(find.byType(PopupMenuButton<String>), findsOneWidget);
    });
  });

  group('backup reminder', () {
    final now = DateTime(2026, 12, 2, 10);
    LedgerData withSettings(AppSettings Function(AppSettings) f) {
      final d = _ledger();
      return d.copyWith(settings: f(d.settings));
    }

    test('is due when there are entries and no recent backup file', () {
      expect(backupDue(_ledger(), now: now), isTrue);
      expect(backupDue(const LedgerData(shop: _shop), now: now), isFalse);
      bool lastWas(Duration ago) => backupDue(
        withSettings((s) => s.copyWith(lastBackup: now.subtract(ago))),
        now: now,
      );
      expect(lastWas(const Duration(days: 6, hours: 23)), isFalse);
      expect(lastWas(const Duration(days: 7)), isTrue);
    });

    test('"later" puts it off for the chosen time only', () {
      final snoozed = withSettings(
        (s) => s.copyWith(backupSnoozedUntil: now.add(const Duration(days: 1))),
      );
      expect(backupDue(snoozed, now: now), isFalse);
      expect(
        backupDue(snoozed, now: now.add(const Duration(days: 1, minutes: 1))),
        isTrue,
      );
    });

    testWidgets('the owner sees it on the home screen and can put it off', (
      tester,
    ) async {
      final c = await _app(tester, _ledger(), pin: '1111');
      final later = find.text('পরে');
      for (var i = 0; i < 20 && later.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
        await tester.pump();
      }
      expect(find.text('হিসাবের ব্যাকআপ রাখা হয়নি'), findsOneWidget);
      await tester.ensureVisible(later);
      await tester.pumpAndSettle();
      await tester.tap(later);
      await tester.pumpAndSettle();
      expect(find.text('হিসাবের ব্যাকআপ রাখা হয়নি'), findsNothing);
      expect(c.read(ledgerProvider).settings.backupSnoozedUntil, isNotNull);
    });

    testWidgets('staff are not asked to make backups', (tester) async {
      await _app(tester, _ledger(), pin: '4444');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -400));
      await tester.pumpAndSettle();
      expect(find.text('হিসাবের ব্যাকআপ রাখা হয়নি'), findsNothing);
    });
  });

  group('problem report', () {
    test('an entry keeps the kind of error and the place, not the words', () {
      final e = describeError(
        const FormatException('রহিম স্টোর 01711000000'),
        StackTrace.fromString(
          '#0 a (package:flutter/x.dart:1)\n'
          '#1 b (package:smartdokandar_app/data/models.dart:10:3)\n',
        ),
        now: DateTime(2026, 12, 2),
      );
      expect(e.what, 'FormatException');
      expect(e.where, contains('models.dart:10'));
      expect(e.where, isNot(contains('package:flutter/x.dart')));
      final text = ErrorLog.report([e], version: appVersion);
      expect(text, isNot(contains('রহিম')));
      expect(text, isNot(contains('01711000000')));
      expect(text, contains(appVersion));
    });

    test('the framework\'s own layout message is kept, shortened', () {
      final e = describeError(
        FlutterError('A RenderFlex overflowed by 12 pixels.\nmore detail'),
        null,
      );
      expect(e.what, 'FlutterError: A RenderFlex overflowed by 12 pixels.');
      expect(e.where, isEmpty);
    });

    test('only the newest fifty are kept, and they can be cleared', () async {
      SharedPreferences.setMockInitialValues({});
      for (var i = 0; i < 55; i++) {
        await ErrorLog.record(
          StateError('x'),
          null,
          now: DateTime(2026, 1, 1).add(Duration(minutes: i)),
        );
      }
      final kept = await ErrorLog.read();
      expect(kept.length, ErrorLog.maxEntries);
      expect(kept.first.at, DateTime(2026, 1, 1, 0, 54));
      expect(kept.last.at, DateTime(2026, 1, 1, 0, 5));
      await ErrorLog.clear();
      expect(await ErrorLog.read(), isEmpty);
    });

    test('a damaged log reads as empty instead of failing', () async {
      SharedPreferences.setMockInitialValues({'error_log_v1': '{oops'});
      expect(await ErrorLog.read(), isEmpty);
      await ErrorLog.record(StateError('x'), null);
      expect((await ErrorLog.read()).length, 1);
    });

    test('the version in reports is the one in pubspec.yaml', () {
      final line = File('pubspec.yaml')
          .readAsLinesSync()
          .firstWhere((l) => l.startsWith('version:'));
      expect(line.split(':').last.trim().split('+').first, appVersion);
    });

    testWidgets('the help page lists recorded problems and can copy them', (
      tester,
    ) async {
      SharedPreferences.setMockInitialValues({});
      await ErrorLog.record(StateError('x'), null);
      final c = await _app(tester, _ledger(), pin: '1111');
      await _go(tester, c, '/help');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.text('১টি সমস্যা ধরা পড়েছে'), findsOneWidget);
      expect(find.text('রিপোর্ট কপি করুন'), findsOneWidget);
      // No support number is configured in tests, so none is offered.
      expect(supportPhone, isNull);
      expect(find.text('সাপোর্টে ফোন করুন'), findsNothing);
      expect(find.text('হোয়াটসঅ্যাপে পাঠান'), findsNothing);
      await tester.tap(find.text('তালিকা মুছুন'));
      await tester.pumpAndSettle();
      expect(find.text('অ্যাপে কোনো সমস্যা ধরা পড়েনি'), findsOneWidget);
    });
  });

  group('privacy and terms', () {
    test('both pages are open at every stage of signing in', () {
      for (final page in ['/privacy', '/terms']) {
        for (final signedIn in [true, false]) {
          for (final locked in [true, false]) {
            expect(
              gateRedirect(
                location: page,
                signedIn: signedIn,
                hasShop: signedIn,
                locked: locked,
              ),
              isNull,
            );
          }
        }
      }
      expect(
        gateRedirect(
          location: '/home',
          signedIn: false,
          hasShop: false,
          locked: false,
        ),
        '/login',
      );
    });

    testWidgets('they can be read from the login screen before signing in', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1;
      addTearDown(tester.view.reset);
      final c = ProviderContainer(
        overrides: [
          ledgerRepositoryProvider.overrideWithValue(MemoryLedgerRepository()),
          authRepositoryProvider.overrideWithValue(MemoryAuthRepository()),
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
      await tester.ensureVisible(find.text('গোপনীয়তা নীতি'));
      await tester.tap(find.text('গোপনীয়তা নীতি'));
      await tester.pumpAndSettle();
      expect(find.text('তথ্য কোথায় থাকে'), findsOneWidget);
      expect(find.textContaining('খসড়া'), findsOneWidget);
      expect(find.byType(BackButton), findsOneWidget);
      await tester.tap(find.byType(BackButton));
      await tester.pumpAndSettle();
      await tester.ensureVisible(find.text('ব্যবহারের শর্ত'));
      await tester.tap(find.text('ব্যবহারের শর্ত'));
      await tester.pumpAndSettle();
      expect(find.text('হিসাব হারানোর ঝুঁকি'), findsOneWidget);
      expect(tester.takeException(), isNull);
    });

    testWidgets('they are listed on the More page', (tester) async {
      final c = await _app(tester, _ledger(), pin: '2222');
      await _go(tester, c, '/more');
      await tester.drag(find.byType(Scrollable).first, const Offset(0, -3000));
      await tester.pumpAndSettle();
      expect(find.text('গোপনীয়তা নীতি'), findsOneWidget);
      expect(find.text('ব্যবহারের শর্ত'), findsOneWidget);
    });
  });
}
