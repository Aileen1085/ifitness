import 'dart:convert';

import 'package:sqflite/sqflite.dart';

import 'models.dart';

class Record {
  const Record(this.kind, this.id, this.day, this.data);
  final String kind, id;
  final String? day;
  final Json data;
}

abstract interface class Repository {
  Future<List<Record>> read();
  Future<void> put(Record value);
  Future<void> putAll(List<Record> values);
  Future<void> remove(String kind, String id);
  Future<void> clear();
}

class SqliteRepository implements Repository {
  SqliteRepository(this._db);
  final Database _db;

  static Future<SqliteRepository> open() async {
    final folder = await getDatabasesPath();
    final database = await openDatabase(
      '$folder/exercise_diary.sqlite',
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE local_record (
            kind TEXT NOT NULL, id TEXT NOT NULL, day TEXT, payload TEXT NOT NULL,
            PRIMARY KEY (kind, id)
          )
        ''');
        await db.execute(
          'CREATE INDEX records_by_day ON local_record (kind, day)',
        );
      },
    );
    return SqliteRepository(database);
  }

  @override
  Future<List<Record>> read() async => (await _db.query('local_record'))
      .map(
        (row) => Record(
          row['kind'] as String,
          row['id'] as String,
          row['day'] as String?,
          jsonDecode(row['payload'] as String) as Json,
        ),
      )
      .toList();

  @override
  Future<void> put(Record value) async {
    await _db.insert(
      'local_record',
      _row(value),
      conflictAlgorithm: ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> putAll(List<Record> values) async {
    final batch = _db.batch();
    for (final value in values) {
      batch.insert(
        'local_record',
        _row(value),
        conflictAlgorithm: ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  Map<String, Object?> _row(Record value) => {
    'kind': value.kind,
    'id': value.id,
    'day': value.day,
    'payload': jsonEncode(value.data),
  };

  @override
  Future<void> remove(String kind, String id) async {
    await _db.delete(
      'local_record',
      where: 'kind = ? AND id = ?',
      whereArgs: [kind, id],
    );
  }

  @override
  Future<void> clear() async {
    await _db.delete('local_record');
  }
}
