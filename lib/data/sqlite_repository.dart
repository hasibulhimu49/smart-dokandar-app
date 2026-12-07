/// Ledger storage in an on-device SQLite database.
///
/// Every customer, product, transaction and so on is one row. A save compares
/// the new ledger with the one last written and touches only the rows that
/// changed, so recording a sale stays fast however long the history gets.
library;

import 'dart:convert';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';
import 'repositories.dart';

typedef DatabaseOpener = Future<Database> Function();

class _Row {
  const _Row(this.item, this.ord);
  final Object item;
  final int ord;
}

class SqliteLedgerRepository implements LedgerRepository {
  /// [legacy] is the storage used by earlier versions; a ledger found there
  /// is moved into the database the first time it is read.
  SqliteLedgerRepository({DatabaseOpener? open, this.legacy})
    : _open = open ?? _openOnDevice;

  final DatabaseOpener _open;
  final LedgerRepository? legacy;

  Database? _database;

  /// What the database currently holds, by kind then id.
  Map<String, Map<String, _Row>>? _rows;
  Map<String, String> _meta = {};
  Future<void> _queue = Future.value();

  static const _kinds = [
    'customers',
    'suppliers',
    'products',
    'txns',
    'moves',
    'staff',
  ];

  static Future<Database> _openOnDevice() async => openDatabase(
    p.join(await getDatabasesPath(), 'ledger.db'),
    version: 1,
    onCreate: (db, _) => createTables(db),
  );

  static Future<void> createTables(DatabaseExecutor db) async {
    await db.execute(
      'CREATE TABLE IF NOT EXISTS rows ('
      'kind TEXT NOT NULL, id TEXT NOT NULL, ord INTEGER NOT NULL, '
      'body TEXT NOT NULL, PRIMARY KEY (kind, id))',
    );
    await db.execute(
      'CREATE TABLE IF NOT EXISTS meta ('
      'key TEXT NOT NULL PRIMARY KEY, body TEXT NOT NULL)',
    );
  }

  Future<Database> _db() async => _database ??= await _open();

  static String _idOf(Object o) => switch (o) {
    Party v => v.id,
    Product v => v.id,
    Txn v => v.id,
    StockMove v => v.id,
    Staff v => v.id,
    _ => throw StateError('unknown ledger row'),
  };

  static Map<String, dynamic> _jsonOf(Object o) => switch (o) {
    Party v => v.toJson(),
    Product v => v.toJson(),
    Txn v => v.toJson(),
    StockMove v => v.toJson(),
    Staff v => v.toJson(),
    _ => throw StateError('unknown ledger row'),
  };

  static Object _parse(String kind, Map<String, dynamic> j) => switch (kind) {
    'customers' || 'suppliers' => Party.fromJson(j),
    'products' => Product.fromJson(j),
    'txns' => Txn.fromJson(j),
    'moves' => StockMove.fromJson(j),
    'staff' => Staff.fromJson(j),
    _ => throw StateError('unknown ledger row'),
  };

  static List<Object> _listOf(LedgerData d, String kind) => switch (kind) {
    'customers' => d.customers,
    'suppliers' => d.suppliers,
    'products' => d.products,
    'txns' => d.txns,
    'moves' => d.moves,
    'staff' => d.staff,
    _ => throw StateError('unknown ledger row'),
  };

  @override
  Future<LedgerData?> load() async {
    final db = await _db();
    final rows = await db.query('rows');
    final meta = await db.query('meta');
    if (rows.isEmpty && meta.isEmpty) {
      _rows = {for (final k in _kinds) k: {}};
      _meta = {};
      final old = await legacy?.load();
      if (old == null) return null;
      await _write(old);
      await legacy!.clear();
      return old;
    }
    try {
      final seen = <String, Map<String, _Row>>{for (final k in _kinds) k: {}};
      for (final r in rows) {
        final kind = r['kind']! as String;
        final item = _parse(
          kind,
          Map<String, dynamic>.from(jsonDecode(r['body']! as String) as Map),
        );
        seen[kind]![r['id']! as String] = _Row(item, r['ord']! as int);
      }
      final m = {
        for (final r in meta) r['key']! as String: r['body']! as String,
      };
      List<T> list<T>(String kind) {
        final sorted = seen[kind]!.values.toList()
          ..sort((a, b) => a.ord.compareTo(b.ord));
        return [for (final r in sorted) r.item as T];
      }

      final shop = jsonDecode(m['shop'] ?? 'null');
      final settings = jsonDecode(m['settings'] ?? 'null');
      final data = LedgerData(
        shop: shop == null
            ? null
            : Shop.fromJson(Map<String, dynamic>.from(shop as Map)),
        customers: list('customers'),
        suppliers: list('suppliers'),
        products: list('products'),
        txns: list('txns'),
        moves: list('moves'),
        staff: list('staff'),
        settings: settings == null
            ? const AppSettings()
            : AppSettings.fromJson(Map<String, dynamic>.from(settings as Map)),
        nextMemo: (jsonDecode(m['nextMemo'] ?? '1001') as num).toInt(),
      );
      _rows = seen;
      _meta = m;
      return data;
    } catch (_) {
      // Keep the damaged rows aside so nothing is silently destroyed, then
      // let the next launch start from an empty ledger.
      await db.transaction((t) async {
        await t.execute('DROP TABLE IF EXISTS rows_unreadable');
        await t.execute('DROP TABLE IF EXISTS meta_unreadable');
        await t.execute('ALTER TABLE rows RENAME TO rows_unreadable');
        await t.execute('ALTER TABLE meta RENAME TO meta_unreadable');
        await createTables(t);
      });
      _rows = {for (final k in _kinds) k: {}};
      _meta = {};
      throw const LedgerUnreadable();
    }
  }

  /// Saves run one after another so two quick changes cannot interleave.
  @override
  Future<void> save(LedgerData data) {
    final done = _queue.then((_) => _write(data));
    _queue = done.then((_) {}, onError: (_) {});
    return done;
  }

  Future<void> _write(LedgerData data) async {
    final db = await _db();
    if (_rows == null) await load();
    final before = _rows!;
    final after = <String, Map<String, _Row>>{};
    final meta = {
      'shop': jsonEncode(data.shop?.toJson()),
      'settings': jsonEncode(data.settings.toJson()),
      'nextMemo': jsonEncode(data.nextMemo),
    };

    await db.transaction((t) async {
      final batch = t.batch();
      for (final kind in _kinds) {
        final old = before[kind]!;
        final items = _listOf(data, kind);
        final ords = _order(items, old);
        final now = <String, _Row>{};
        for (var i = 0; i < items.length; i++) {
          final item = items[i];
          final id = _idOf(item);
          final prev = old[id];
          final ord = ords[i];
          if (prev == null || !identical(prev.item, item)) {
            batch.insert('rows', {
              'kind': kind,
              'id': id,
              'ord': ord,
              'body': jsonEncode(_jsonOf(item)),
            }, conflictAlgorithm: ConflictAlgorithm.replace);
          } else if (prev.ord != ord) {
            batch.update(
              'rows',
              {'ord': ord},
              where: 'kind = ? AND id = ?',
              whereArgs: [kind, id],
            );
          }
          now[id] = _Row(item, ord);
        }
        for (final id in old.keys) {
          if (!now.containsKey(id)) {
            batch.delete(
              'rows',
              where: 'kind = ? AND id = ?',
              whereArgs: [kind, id],
            );
          }
        }
        after[kind] = now;
      }
      for (final e in meta.entries) {
        if (_meta[e.key] != e.value) {
          batch.insert('meta', {
            'key': e.key,
            'body': e.value,
          }, conflictAlgorithm: ConflictAlgorithm.replace);
        }
      }
      await batch.commit(noResult: true);
    });
    // Only remember the new state once the database really has it.
    _rows = after;
    _meta = meta;
  }

  /// Sort keys that reproduce the order of [items]. Rows already stored keep
  /// their key; new rows at the front or the end get keys beyond the existing
  /// range. Any other reshuffle renumbers the whole list.
  static List<int> _order(List<Object> items, Map<String, _Row> old) {
    final n = items.length;
    final ords = List<int?>.generate(n, (i) => old[_idOf(items[i])]?.ord);
    var a = 0;
    while (a < n && ords[a] == null) {
      a++;
    }
    var b = n;
    while (b > a && ords[b - 1] == null) {
      b--;
    }
    var inOrder = true;
    for (var i = a; i < b && inOrder; i++) {
      final o = ords[i];
      inOrder = o != null && (i == a || o > ords[i - 1]!);
    }
    if (!inOrder || a == b) return List.generate(n, (i) => i);
    final first = ords[a]!;
    final last = ords[b - 1]!;
    return [
      for (var i = 0; i < n; i++)
        if (i < a)
          first - (a - i)
        else if (i >= b)
          last + (i - b + 1)
        else
          ords[i]!,
    ];
  }

  @override
  Future<void> clear() async {
    final db = await _db();
    await db.transaction((t) async {
      await t.delete('rows');
      await t.delete('meta');
    });
    _rows = {for (final k in _kinds) k: {}};
    _meta = {};
  }
}
