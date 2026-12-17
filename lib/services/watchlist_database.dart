import 'package:flutter/foundation.dart';
import 'package:path/path.dart' as path;
import 'package:sqflite/sqflite.dart';
import 'package:sqflite_common_ffi_web/sqflite_ffi_web.dart';

import '../models/watchlist_entry.dart';

class WatchlistDatabase {
  WatchlistDatabase._();

  static final instance = WatchlistDatabase._();
  static const _table = 'watchlist_entries';
  static const _name = 'cinepocket_watchlist.db';

  static bool get isSupported =>
      kIsWeb ||
      const {
        TargetPlatform.android,
        TargetPlatform.iOS,
        TargetPlatform.macOS,
      }.contains(defaultTargetPlatform);

  Future<Database>? _opening;

  Future<Database> _database() async {
    final opening = _opening ??= _open();
    try {
      return await opening;
    } catch (_) {
      if (identical(_opening, opening)) _opening = null;
      rethrow;
    }
  }

  Future<Database> _open() async {
    final factory = kIsWeb ? databaseFactoryFfiWeb : databaseFactory;
    final location = kIsWeb
        ? _name
        : path.join(await factory.getDatabasesPath(), _name);

    return factory.openDatabase(
      location,
      options: OpenDatabaseOptions(
        version: 1,
        onCreate: (db, _) async {
          await db.execute('''
          CREATE TABLE watchlist_entries (
            id INTEGER PRIMARY KEY,
            title TEXT NOT NULL,
            search_title TEXT NOT NULL,
            year INTEGER,
            watched INTEGER NOT NULL CHECK (watched IN (0, 1)),
            notes TEXT NOT NULL
          )
        ''');
        },
      ),
    );
  }

  Future<int> insert(WatchlistEntry entry) async {
    final db = await _database();
    return await db.insert(_table, entry.toMap());
  }

  Future<List<WatchlistEntry>> list({String search = ''}) async {
    final db = await _database();
    final term = search
        .trim()
        .toLowerCase()
        .replaceAll('!', '!!')
        .replaceAll('%', '!%')
        .replaceAll('_', '!_');
    final rows = await db.query(
      _table,
      where: term.isEmpty ? null : "search_title LIKE ? ESCAPE '!'",
      whereArgs: term.isEmpty ? null : ['%$term%'],
      orderBy: 'search_title ASC, id ASC',
    );
    return rows.map(WatchlistEntry.fromMap).toList();
  }

  Future<void> update(WatchlistEntry entry) async {
    final id = entry.id;
    if (id == null) throw ArgumentError.notNull('entry.id');
    final db = await _database();
    final values = entry.toMap()..remove('id');
    final changed = await db.update(
      _table,
      values,
      where: 'id = ?',
      whereArgs: [id],
    );
    if (changed == 0) throw StateError('Registro inexistente.');
  }

  Future<void> delete(int id) async {
    final db = await _database();
    await db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }
}
