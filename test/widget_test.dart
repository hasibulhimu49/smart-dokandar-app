import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:smartdokandar_app/app/app.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/providers.dart';
import 'package:smartdokandar_app/data/repositories.dart';
import 'package:smartdokandar_app/data/seed.dart';

const _shop = Shop(
  name: 'করিম স্টোর',
  owner: 'আব্দুল করিম',
  phone: '01711000000',
  type: 'মুদি ও জেনারেল স্টোর',
);

Future<MemoryLedgerRepository> _pump(
  WidgetTester tester, {
  LedgerData? ledger,
  String? phone,
  Size size = const Size(390, 844),
}) async {
  tester.view.physicalSize = size;
  tester.view.devicePixelRatio = 1;
  addTearDown(tester.view.reset);
  final repo = MemoryLedgerRepository(ledger);
  await tester.pumpWidget(
    ProviderScope(
      overrides: [
        ledgerRepositoryProvider.overrideWithValue(repo),
        authRepositoryProvider.overrideWithValue(MemoryAuthRepository(phone)),
      ],
      child: const SmartDokandarApp(),
    ),
  );
  await tester.pumpAndSettle();
  return repo;
}

void main() {
  testWidgets('first launch: login, OTP, shop setup, then home', (
    tester,
  ) async {
    final repo = await _pump(tester);
    expect(find.text('লগইন বা শুরু করুন'), findsOneWidget);

    // An invalid number is rejected in place.
    await tester.enterText(find.byType(TextFormField), '123');
    await tester.tap(find.text('ওটিপি কোড পাঠান'));
    await tester.pumpAndSettle();
    expect(find.text('১১ সংখ্যার সঠিক মোবাইল নম্বর দিন'), findsOneWidget);

    await tester.enterText(find.byType(TextFormField), '01711000000');
    await tester.tap(find.text('ওটিপি কোড পাঠান'));
    await tester.pumpAndSettle();
    expect(find.text('লগইন নিশ্চিত করুন'), findsOneWidget);

    // A wrong code shows an error and stays on the screen.
    await tester.enterText(find.byType(TextField), '0000');
    await tester.pumpAndSettle();
    expect(find.text('কোডটি সঠিক নয়, আবার চেষ্টা করুন'), findsOneWidget);

    await tester.enterText(find.byType(TextField), '1234');
    await tester.pumpAndSettle();
    expect(find.text('আপনার দোকানের তথ্য দিন'), findsOneWidget);

    // Required fields are enforced.
    await tester.tap(find.text('দোকান চালু করুন'));
    await tester.pumpAndSettle();
    expect(find.text('দোকানের নাম লিখুন'), findsOneWidget);

    final fields = find.byType(TextFormField);
    await tester.enterText(fields.at(0), 'করিম স্টোর');
    await tester.enterText(fields.at(1), 'আব্দুল করিম');
    await tester.tap(find.text('দোকান চালু করুন'));
    await tester.pumpAndSettle();

    expect(find.text('আজকের বিক্রি'), findsOneWidget);
    expect(find.text('করিম স্টোর'), findsOneWidget);
    expect(repo.data?.shop?.name, 'করিম স্টোর');
    expect(repo.data!.products, isNotEmpty);
  });

  testWidgets('returning user lands on home and can switch tabs', (
    tester,
  ) async {
    await _pump(
      tester,
      ledger: withSampleData(const LedgerData(shop: _shop)),
      phone: '01711000000',
    );
    expect(find.text('আজকের বিক্রি'), findsOneWidget);

    await tester.tap(find.text('পণ্য'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন পণ্য'), findsOneWidget);
    expect(find.text('চাল (মিনিকেট)'), findsOneWidget);

    await tester.tap(find.text('কাস্টমার'));
    await tester.pumpAndSettle();
    expect(find.text('নতুন কাস্টমার'), findsOneWidget);
    expect(find.text('রহিম ভাই'), findsOneWidget);

    await tester.tap(find.text('রিপোর্ট'));
    await tester.pumpAndSettle();
    expect(find.text('লাভের হিসাব'), findsOneWidget);

    // Dealers open from the home screen, on top of the tabs.
    await tester.tap(find.text('হিসাব'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('ডিলার'));
    await tester.pumpAndSettle();
    expect(find.text('এবিসি ট্রেডার্স'), findsOneWidget);
    await tester.tap(find.byType(BackButton));
    await tester.pumpAndSettle();

    await tester.tap(find.text('আরও'));
    await tester.pumpAndSettle();
    expect(find.text('ডাটা ও ব্যাকআপ'), findsOneWidget);
  });

  testWidgets('a cash sale is saved and shows its receipt', (tester) async {
    final repo = await _pump(
      tester,
      ledger: withSampleData(const LedgerData(shop: _shop)),
      phone: '01711000000',
    );
    final before = repo.data!.txns.length;
    final riceBefore = repo.data!.products
        .firstWhere((p) => p.id == 'sample-p1')
        .stock;

    await tester.tap(find.text('বিক্রি করি'));
    await tester.pumpAndSettle();
    expect(find.text('পণ্য বিক্রি'), findsOneWidget);

    // Finishing with an empty cart is refused.
    await tester.tap(find.textContaining('বিক্রি শেষ করুন'));
    await tester.pumpAndSettle();
    expect(find.text('অন্তত একটি পণ্য যোগ করুন'), findsOneWidget);

    await tester.tap(find.text('পণ্য যোগ করুন'));
    await tester.pumpAndSettle();
    await tester.tap(find.text('চাল (মিনিকেট)'));
    await tester.pumpAndSettle();
    expect(find.text('বিক্রি শেষ করুন (৳ ৬৫)'), findsOneWidget);

    await tester.tap(find.text('বিক্রি শেষ করুন (৳ ৬৫)'));
    await tester.pumpAndSettle();
    expect(find.text('বিক্রি সম্পন্ন ও খাতায় যুক্ত হয়েছে'), findsOneWidget);
    expect(repo.data!.txns.length, before + 1);
    expect(
      repo.data!.products.firstWhere((p) => p.id == 'sample-p1').stock,
      riceBefore - 1,
    );
  });

  testWidgets('an empty shop shows empty states, not blank pages', (
    tester,
  ) async {
    await _pump(
      tester,
      ledger: const LedgerData(shop: _shop),
      phone: '01711000000',
      size: const Size(320, 568),
    );
    // On a small phone the empty state sits below the fold.
    await tester.scrollUntilVisible(
      find.text('এখনও কোনো লেনদেন নেই'),
      200,
      scrollable: find.byType(Scrollable).first,
    );
    expect(find.text('এখনও কোনো লেনদেন নেই'), findsOneWidget);
    await tester.tap(find.text('পণ্য'));
    await tester.pumpAndSettle();
    expect(find.text('এখনও কোনো পণ্য নেই'), findsOneWidget);
    await tester.tap(find.text('কাস্টমার'));
    await tester.pumpAndSettle();
    expect(find.text('এখনও কোনো কাস্টমার নেই'), findsOneWidget);
  });

  testWidgets('a saved PIN locks the app until it is entered', (tester) async {
    await _pump(
      tester,
      ledger: const LedgerData(
        shop: _shop,
        settings: AppSettings(pin: '4321'),
      ),
      phone: '01711000000',
    );
    expect(find.text('পিন দিয়ে খাতা খুলুন'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '1111');
    await tester.pumpAndSettle();
    expect(find.text('পিন সঠিক নয়'), findsOneWidget);
    await tester.enterText(find.byType(TextField), '4321');
    await tester.pumpAndSettle();
    expect(find.text('আজকের বিক্রি'), findsOneWidget);
  });
}
