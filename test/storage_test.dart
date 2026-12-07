import 'dart:convert';

import 'package:flutter_test/flutter_test.dart';
import 'package:smartdokandar_app/data/ledger_ops.dart';
import 'package:smartdokandar_app/data/models.dart';
import 'package:smartdokandar_app/data/repositories.dart';
import 'package:smartdokandar_app/data/seed.dart';
import 'package:smartdokandar_app/data/sqlite_repository.dart';
import 'package:sqflite_common_ffi/sqflite_ffi.dart';

const _shop = Shop(
  name: 'টেস্ট স্টোর',
  owner: 'মালিক',
  phone: '01700000000',
  type: 'মুদি',
);

String _text(LedgerData? d) => jsonEncode(d?.toJson());

Future<int> _changes(Database db) async =>
    (await db.rawQuery('SELECT total_changes() AS n')).first['n']! as int;

void main() {
  sqfliteFfiInit();
  late Database db;

  setUp(() async {
    db = await databaseFactoryFfi.openDatabase(inMemoryDatabasePath);
    await SqliteLedgerRepository.createTables(db);
  });
  tearDown(() => db.close());

  SqliteLedgerRepository repo({LedgerRepository? legacy}) =>
      SqliteLedgerRepository(open: () async => db, legacy: legacy);

  test('nothing saved yet reads as null', () async {
    expect(await repo().load(), isNull);
  });

  test('a ledger reads back exactly as saved, in the same order', () async {
    final data = withSampleData(const LedgerData(shop: _shop));
    await repo().save(data);
    expect(_text(await repo().load()), _text(data));
  });

  test('a sale writes only the rows it touched', () async {
    final r = repo();
    var data = withSampleData(const LedgerData(shop: _shop));
    await r.save(data);
    final before = await _changes(db);

    final rice = data.products.firstWhere((p) => p.id == 'sample-p1');
    data = data
        .recordSale(
          items: [
            LineItem(
              productId: rice.id,
              name: rice.name,
              unit: rice.unit,
              qty: 2,
              price: rice.salePrice,
            ),
          ],
          paid: 130,
        )
        .$1;
    await r.save(data);

    // One transaction, one stock move, one product, the memo counter.
    expect(await _changes(db) - before, lessThanOrEqualTo(4));
    expect(_text(await repo().load()), _text(data));
  });

  test('edits and deletions are kept', () async {
    final r = repo();
    var data = withSampleData(const LedgerData(shop: _shop));
    await r.save(data);
    data = data.deleteTxn(data.txns.first.id);
    data = data.saveCustomer(data.customers.first.copyWith(name: 'নতুন নাম'));
    data = data.removeCustomer('sample-c3');
    await r.save(data);
    expect(_text(await repo().load()), _text(data));
  });

  test('a reordered list keeps its new order', () async {
    final r = repo();
    final data = withSampleData(const LedgerData(shop: _shop));
    await r.save(data);
    final shuffled = data.copyWith(products: data.products.reversed.toList());
    await r.save(shuffled);
    expect(_text(await repo().load()), _text(shuffled));
  });

  test('clearing removes everything', () async {
    final r = repo();
    await r.save(withSampleData(const LedgerData(shop: _shop)));
    await r.clear();
    expect(await repo().load(), isNull);
  });

  test('a ledger from the old storage is moved into the database', () async {
    final data = withSampleData(const LedgerData(shop: _shop));
    final old = MemoryLedgerRepository(data);
    expect(_text(await repo(legacy: old).load()), _text(data));
    expect(old.data, isNull);
    expect(_text(await repo().load()), _text(data));
  });

  test('unreadable rows are set aside, not destroyed', () async {
    await repo().save(withSampleData(const LedgerData(shop: _shop)));
    await db.update('rows', {'body': '{broken'}, where: "id = 'sample-p1'");
    final total = (await db.query('rows')).length;

    await expectLater(repo().load(), throwsA(isA<LedgerUnreadable>()));
    expect((await db.query('rows_unreadable')).length, total);
    expect(await repo().load(), isNull);
  });

  test('saving stays fast with a long history', () async {
    final r = repo();
    final start = DateTime(2025);
    var data = withSampleData(const LedgerData(shop: _shop));
    data = data.copyWith(
      txns: [
        for (var i = 30000; i > 0; i--)
          Txn(
            id: 'old-$i',
            type: TxnType.expense,
            date: start.add(Duration(minutes: i)),
            total: 10,
            paid: 10,
            category: 'চা/নাস্তা',
          ),
        ...data.txns,
      ],
    );
    await r.save(data);

    final watch = Stopwatch()..start();
    final next = data.recordExpense(category: 'চা/নাস্তা', amount: 20);
    await r.save(next);
    watch.stop();
    expect(
      watch.elapsedMilliseconds,
      lessThan(500),
      reason: 'one more entry on 30,000 took too long',
    );
    expect(
      (await db.query('rows', where: "kind = 'txns'")).length,
      next.txns.length,
    );
  });
}
