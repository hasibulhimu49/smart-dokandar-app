// Opens every route under harsh conditions (small screen, enlarged text,
// very long names, empty data) and fails on any layout or build exception.
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:shared_preferences/shared_preferences.dart';
import 'package:smartdokandar_app/app/app.dart';
import 'package:smartdokandar_app/app/router.dart';
import 'package:smartdokandar_app/data/ledger_ops.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/providers.dart';
import 'package:smartdokandar_app/data/repositories.dart';
import 'package:smartdokandar_app/data/seed.dart';

const _long =
    'মেসার্স আলহাজ্ব মোহাম্মদ আব্দুল করিম এন্ড সন্স জেনারেল স্টোর ও পাইকারি বিক্রয় কেন্দ্র';

const _shop = Shop(
  name: _long,
  owner: 'আলহাজ্ব মোহাম্মদ আব্দুল করিম উদ্দিন সরকার',
  phone: '01711000000',
  type: 'মুদি ও জেনারেল স্টোর',
  address: 'দোকান নং ১২, চকবাজার লেন, পুরান ঢাকা, ঢাকা-১২১১, বাংলাদেশ',
);

LedgerData _stressData() {
  const customer = Party(
    id: 'long-c',
    name: _long,
    phone: '01812345678',
    address: _long,
  );
  const supplier = Party(id: 'long-s', name: _long, phone: '01912345678');
  const product = Product(
    id: 'long-p',
    name: _long,
    unit: 'প্যাকেট',
    salePrice: 123456.75,
    buyPrice: 100000,
    stock: 98765.5,
    alertLevel: 100000,
    supplierId: 'long-s',
  );
  var d = withSampleData(const LedgerData(shop: _shop))
      .saveCustomer(customer, openingDue: 9876543.25)
      .saveSupplier(supplier, openingDue: 1234567)
      .saveProduct(product)
      .saveStaff(
        Staff(
          id: 'st1',
          name: _long,
          phone: '01612345678',
          permissions: {...Permission.values},
        ),
      );
  d = d
      .recordSale(
        customer: customer,
        items: const [
          LineItem(
            productId: 'long-p',
            name: _long,
            unit: 'প্যাকেট',
            qty: 12.5,
            price: 123456.75,
          ),
        ],
        paid: 100,
        method: PayMethod.bank,
        note: _long,
      )
      .$1;
  d = d
      .recordQuickSale(
        customer: customer,
        amount: 7654321.5,
        paid: 100.25,
        note: _long,
      )
      .$1;
  return d.recordExpense(category: 'অন্যান্য', amount: 55555, note: _long);
}

List<String> _routes(LedgerData d) => [
  '/home',
  '/stock',
  '/customers',
  '/suppliers',
  '/more',
  '/sale',
  '/sale?customer=long-c',
  '/purchase',
  '/purchase?supplier=long-s',
  '/stock/new',
  '/stock/long-p',
  '/stock/long-p/edit',
  '/customers/long-c',
  '/customers/long-c/payment',
  '/suppliers/long-s',
  '/suppliers/long-s/payment',
  '/money',
  '/expenses',
  '/transactions',
  for (final t in d.txns.take(4)) '/transactions/${t.id}?done=1',
  '/report',
  '/reminders',
  '/alerts',
  '/staff',
  '/settings/shop',
  '/settings/receipt',
  '/settings/security',
  '/settings/backup',
  '/help',
  '/privacy',
  '/terms',
  // Stale or mistyped links must show a message, never crash.
  '/stock/missing',
  '/customers/missing',
  '/customers/missing/payment',
  '/suppliers/missing',
  '/transactions/missing',
  '/no/such/page',
];

Future<ProviderContainer> _start(
  WidgetTester tester,
  LedgerData ledger, {
  required Size size,
  double textScale = 1,
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  tester.platformDispatcher.textScaleFactorTestValue = textScale;
  addTearDown(tester.view.reset);
  addTearDown(tester.platformDispatcher.clearTextScaleFactorTestValue);
  final container = ProviderContainer(
    overrides: [
      ledgerRepositoryProvider.overrideWithValue(
        MemoryLedgerRepository(ledger),
      ),
      authRepositoryProvider.overrideWithValue(
        MemoryAuthRepository('01711000000'),
      ),
    ],
  );
  addTearDown(container.dispose);
  await tester.pumpWidget(
    UncontrolledProviderScope(
      container: container,
      child: const SmartDokandarApp(),
    ),
  );
  await tester.pumpAndSettle();
  return container;
}

Future<void> _sweep(
  WidgetTester tester,
  ProviderContainer container,
  List<String> routes,
) async {
  final router = container.read(routerProvider);
  final failures = <String>[];
  for (final route in routes) {
    router.go(route);
    await tester.pumpAndSettle();
    final opening = tester.takeException();
    if (opening != null) {
      failures.add('opening $route: ${opening.toString().split('\n').first}');
    }
    // Scroll to the end so content below the fold is laid out too.
    final scrollable = find.byType(Scrollable);
    if (scrollable.evaluate().isNotEmpty) {
      await tester.drag(scrollable.first, const Offset(0, -6000));
      await tester.pumpAndSettle();
      if (tester.takeException() != null) failures.add('scrolling $route');
    }
  }
  expect(failures, isEmpty);
}

void main() {
  final data = _stressData();

  testWidgets('every route survives a 320×568 phone with long names', (
    tester,
  ) async {
    final c = await _start(tester, data, size: const Size(320, 568));
    await _sweep(tester, c, _routes(data));
  });

  testWidgets('every route survives 1.5× text on a 360×640 phone', (
    tester,
  ) async {
    final c = await _start(
      tester,
      data,
      size: const Size(360, 640),
      textScale: 1.5,
    );
    await _sweep(tester, c, _routes(data));
  });

  testWidgets('every route survives the largest 2× text on a 412×915 phone', (
    tester,
  ) async {
    final c = await _start(
      tester,
      data,
      size: const Size(412, 915),
      textScale: 2,
    );
    await _sweep(tester, c, _routes(data));
  });

  testWidgets('every route survives a 600×1024 tablet', (tester) async {
    final c = await _start(tester, data, size: const Size(600, 1024));
    await _sweep(tester, c, _routes(data));
  });

  testWidgets('every route works with an empty ledger', (tester) async {
    const empty = LedgerData(shop: _shop);
    final c = await _start(tester, empty, size: const Size(360, 640));
    await _sweep(tester, c, _routes(empty));
  });

  testWidgets('sheets and pickers open without overflow on a small phone', (
    tester,
  ) async {
    final c = await _start(
      tester,
      data,
      size: const Size(320, 568),
      textScale: 1.3,
    );
    final router = c.read(routerProvider);

    Future<void> open(String route, Finder trigger) async {
      router.go(route);
      await tester.pumpAndSettle();
      // Lists build lazily, so the control may not exist until scrolled to.
      for (var i = 0; i < 40 && trigger.evaluate().isEmpty; i++) {
        await tester.drag(find.byType(Scrollable).first, const Offset(0, -150));
        await tester.pump();
      }
      await tester.ensureVisible(trigger.first);
      await tester.pumpAndSettle();
      await tester.tap(trigger.first);
      await tester.pumpAndSettle();
      final err = tester.takeException();
      if (err is FlutterError) debugPrint(err.toStringDeep());
      expect(err, isNull, reason: 'sheet on $route');
      await tester.tap(find.byTooltip('বন্ধ করুন').last);
      await tester.pumpAndSettle();
    }

    await open('/home', find.textContaining('দ্রুত লিখুন'));
    await open('/customers/long-c', find.textContaining('দ্রুত বাকি লিখুন'));
    await open('/customers', find.text('নতুন কাস্টমার'));
    await open('/suppliers', find.text('নতুন ডিলার'));
    await open('/customers/long-c', find.text('বাকির তাগাদা পাঠান'));
    await open('/stock/long-p', find.text('স্টক তুলুন'));
    await open('/stock/long-p', find.text('সমন্বয়'));
    await open('/sale', find.text('বেছে নিন'));
    await open('/sale', find.text('পণ্য যোগ করুন'));
    await open('/purchase', find.text('বেছে নিন'));
    await open('/money', find.text('মিলান'));
    await open('/money', find.text('খরচ লিখুন'));
    await open('/transactions', find.byTooltip('ফিল্টার'));
    await open('/staff', find.text('নতুন'));
    await open('/staff', find.text('ক্ষমতা বদলান'));
  });

  testWidgets('a fast double tap saves a new customer only once', (
    tester,
  ) async {
    const empty = LedgerData(shop: _shop);
    final c = await _start(tester, empty, size: const Size(390, 844));
    c.read(routerProvider).go('/customers');
    await tester.pumpAndSettle();
    await tester.tap(find.text('নতুন কাস্টমার').first);
    await tester.pumpAndSettle();
    await tester.enterText(find.byType(TextFormField).first, 'রহিম');
    final save = find.text('সংরক্ষণ করুন');
    await tester.tap(save);
    await tester.tap(save, warnIfMissed: false);
    await tester.pumpAndSettle();
    expect(c.read(ledgerProvider).customers.length, 1);
  });

  testWidgets('dashboard due cards switch to the matching tab', (tester) async {
    final c = await _start(
      tester,
      withSampleData(const LedgerData(shop: _shop)),
      size: const Size(390, 844),
    );
    await tester.tap(find.text('আজকের বাকি'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন কাস্টমার'), findsOneWidget);
    expect(
      c.read(routerProvider).routerDelegate.currentConfiguration.uri.path,
      '/customers',
    );
  });

  testWidgets('a PIN-protected ledger locks again on request', (tester) async {
    final c = await _start(
      tester,
      const LedgerData(
        shop: _shop,
        settings: AppSettings(pin: '4321'),
      ),
      size: const Size(390, 844),
    );
    await tester.enterText(find.byType(TextField), '4321');
    await tester.pumpAndSettle();
    expect(find.text('আজকের বিক্রি'), findsOneWidget);
    c.read(sessionProvider.notifier).lock();
    await tester.pumpAndSettle();
    expect(find.text('পিন দিয়ে খাতা খুলুন'), findsOneWidget);
  });

  test('an unreadable saved file is set aside, not destroyed', () async {
    SharedPreferences.setMockInitialValues({'ledger_v1': '{not json'});
    final repo = LocalLedgerRepository();
    await expectLater(repo.load(), throwsA(isA<LedgerUnreadable>()));
    final prefs = await SharedPreferences.getInstance();
    expect(prefs.getString('ledger_v1_unreadable'), '{not json');
    expect(await repo.load(), isNull);
  });

  test('saved ledgers load back from device storage', () async {
    SharedPreferences.setMockInitialValues({});
    final repo = LocalLedgerRepository();
    await repo.save(data);
    final loaded = await repo.load();
    expect(loaded!.txns.length, data.txns.length);
    expect(loaded.partyDue('long-c'), data.partyDue('long-c'));
  });
}
