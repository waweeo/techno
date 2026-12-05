import 'dart:convert';
import 'dart:io';

import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

import 'models.dart';

/// All persistence. One SQLite file on the phone; nothing leaves the device.
class Repo {
  final Database _db;
  final String? _file;
  Repo._(this._db, this._file);

  static Future<Repo> open({String? path}) async {
    final file = path ?? p.join(await getDatabasesPath(), 'acidease.db');
    final db = await openDatabase(
      file,
      version: 1,
      onCreate: (db, _) async {
        await db.execute(
          'CREATE TABLE entries(id INTEGER PRIMARY KEY AUTOINCREMENT, kind TEXT, at INTEGER, label TEXT, level INTEGER, extra TEXT)',
        );
        await db.execute(
          'CREATE TABLE chat(id INTEGER PRIMARY KEY AUTOINCREMENT, fromUser INTEGER, text TEXT, card TEXT, at INTEGER)',
        );
        await db.execute('CREATE TABLE kv(k TEXT PRIMARY KEY, v TEXT)');
      },
    );
    return Repo._(db, path == inMemoryDatabasePath ? null : file);
  }

  Future<List<Entry>> entries() async => (await _db.query('entries', orderBy: 'at')).map(Entry.fromRow).toList();

  Future<int> addEntry(Entry e) => _db.insert('entries', e.toRow()..remove('id'));

  Future<void> addEntries(List<Entry> list) async {
    final b = _db.batch();
    for (final e in list) {
      b.insert('entries', e.toRow()..remove('id'));
    }
    await b.commit(noResult: true);
  }

  Future<void> deleteEntry(int id) => _db.delete('entries', where: 'id = ?', whereArgs: [id]);

  Future<List<ChatMsg>> chat() async => (await _db.query('chat', orderBy: 'id')).map(ChatMsg.fromRow).toList();

  Future<int> addChat(ChatMsg m) => _db.insert('chat', m.toRow()..remove('id'));

  Future<Settings> settings() async {
    final r = await _db.query('kv', where: 'k = ?', whereArgs: ['settings']);
    if (r.isEmpty) return const Settings();
    return Settings.fromJson((jsonDecode(r.first['v'] as String) as Map).cast<String, dynamic>());
  }

  Future<void> saveSettings(Settings s) =>
      _db.insert('kv', {'k': 'settings', 'v': jsonEncode(s.toJson())}, conflictAlgorithm: ConflictAlgorithm.replace);

  Future<void> wipe() async {
    await _db.delete('entries');
    await _db.delete('chat');
    await _db.delete('kv');
  }

  /// Size of the database file in bytes (0 for in-memory).
  Future<int> sizeBytes() async {
    if (_file == null) return 0;
    final f = File(_file);
    return await f.exists() ? await f.length() : 0;
  }
}
