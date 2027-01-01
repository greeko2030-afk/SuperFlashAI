import 'package:path/path.dart' as p;
import 'package:sqflite/sqflite.dart';

/// One past mistake and how it was solved.
class ErrorRecord {
  final int? id;
  final String task;
  final String language;
  final String errorMessage;
  final String badCode;
  final String? solution;
  final int hits;
  final DateTime updatedAt;

  const ErrorRecord({
    this.id,
    required this.task,
    required this.language,
    required this.errorMessage,
    required this.badCode,
    this.solution,
    this.hits = 1,
    required this.updatedAt,
  });

  factory ErrorRecord.fromMap(Map<String, Object?> m) => ErrorRecord(
        id: m['id'] as int?,
        task: m['task'] as String,
        language: m['language'] as String,
        errorMessage: m['error_message'] as String,
        badCode: m['bad_code'] as String,
        solution: m['solution'] as String?,
        hits: m['hits'] as int,
        updatedAt: DateTime.fromMillisecondsSinceEpoch(m['updated_at'] as int),
      );
}

class ErrorMemory {
  ErrorMemory._(this._db);

  final Database _db;
  static const _table = 'errors';

  static Future<ErrorMemory> open() async {
    final path = p.join(await getDatabasesPath(), 'superflash_memory.db');
    final db = await openDatabase(
      path,
      version: 1,
      onCreate: (db, _) async {
        await db.execute('''
          CREATE TABLE $_table (
            id INTEGER PRIMARY KEY AUTOINCREMENT,
            fingerprint TEXT NOT NULL UNIQUE,
            task TEXT NOT NULL,
            language TEXT NOT NULL,
            error_message TEXT NOT NULL,
            bad_code TEXT NOT NULL,
            solution TEXT,
            hits INTEGER NOT NULL DEFAULT 1,
            updated_at INTEGER NOT NULL
          )
        ''');
      },
    );
    return ErrorMemory._(db);
  }

  /// Saves an error. The same error seen again raises its hit count.
  /// Returns the row id, which can be passed to [addSolution].
  Future<int> save({
    required String task,
    required String language,
    required String errorMessage,
    required String badCode,
    String? solution,
  }) async {
    final lang = language.trim().toLowerCase();
    final error = _redact(errorMessage);
    final fingerprint = '$lang|${_normalize(error)}';
    final values = <String, Object?>{
      'task': _redact(task),
      'language': lang,
      'error_message': _clip(error, 4000),
      'bad_code': _clip(_redact(badCode), 8000),
      'updated_at': DateTime.now().millisecondsSinceEpoch,
      if (solution != null) 'solution': _clip(_redact(solution), 8000),
    };

    return _db.transaction((txn) async {
      final found = await txn.query(_table,
          columns: ['id', 'hits'],
          where: 'fingerprint = ?',
          whereArgs: [fingerprint],
          limit: 1);
      if (found.isEmpty) {
        return txn.insert(_table, {...values, 'fingerprint': fingerprint});
      }
      final id = found.first['id'] as int;
      await txn.update(
          _table, {...values, 'hits': (found.first['hits'] as int) + 1},
          where: 'id = ?', whereArgs: [id]);
      return id;
    });
  }

  Future<void> addSolution(int id, String solution) async {
    await _db.update(
      _table,
      {
        'solution': _clip(_redact(solution), 8000),
        'updated_at': DateTime.now().millisecondsSinceEpoch,
      },
      where: 'id = ?',
      whereArgs: [id],
    );
  }

  /// Keyword search over recent errors, best match first.
  Future<List<ErrorRecord>> findRelevant(
    String query, {
    String? language,
    int limit = 5,
  }) async {
    final words = _tokens(query);
    if (words.isEmpty) return [];

    final rows = await _db.query(
      _table,
      where: language == null ? null : 'language = ?',
      whereArgs: language == null ? null : [language.trim().toLowerCase()],
      orderBy: 'updated_at DESC',
      limit: 500,
    );

    final scored = <MapEntry<ErrorRecord, int>>[];
    for (final row in rows) {
      final r = ErrorRecord.fromMap(row);
      final matched = words
          .intersection(_tokens('${r.task} ${r.errorMessage} ${r.solution ?? ''}'))
          .length;
      if (matched == 0) continue;
      // Solved errors are more useful than unsolved ones.
      final score = matched * 10 + (r.solution != null ? 5 : 0) + r.hits.clamp(0, 5);
      scored.add(MapEntry(r, score));
    }
    scored.sort((a, b) => b.value.compareTo(a.value));
    return scored.take(limit).map((e) => e.key).toList();
  }

  /// Turns records into text that can be added to a prompt.
  static String formatForPrompt(List<ErrorRecord> records) {
    if (records.isEmpty) return 'No past lessons.';
    final out = StringBuffer();
    for (var i = 0; i < records.length; i++) {
      final r = records[i];
      out
        ..writeln('Lesson ${i + 1} (${r.language})')
        ..writeln('Error: ${_clip(r.errorMessage, 800)}')
        ..writeln('Code that failed: ${_clip(r.badCode, 1200)}')
        ..writeln('Fix: ${r.solution == null ? 'not solved yet, avoid this approach' : _clip(r.solution!, 1200)}')
        ..writeln();
    }
    return out.toString();
  }

  Future<List<ErrorRecord>> all() async {
    final rows = await _db.query(_table, orderBy: 'updated_at DESC');
    return rows.map(ErrorRecord.fromMap).toList();
  }

  Future<void> delete(int id) async {
    await _db.delete(_table, where: 'id = ?', whereArgs: [id]);
  }

  Future<void> close() => _db.close();

  static Set<String> _tokens(String text) => text
      .toLowerCase()
      .split(RegExp(r'[^\p{L}\p{M}\p{N}_]+', unicode: true))
      .where((w) => w.length > 2)
      .toSet();

  static String _normalize(String error) => _clip(
      error.toLowerCase().replaceAll(RegExp(r'\d+'), '#').replaceAll(RegExp(r'\s+'), ' ').trim(),
      300);

  static String _clip(String s, int max) => s.length <= max ? s : s.substring(0, max);

  /// Keeps API keys and tokens out of the database and prompts.
  static String _redact(String s) => s.replaceAll(
      RegExp(r'AIza[0-9A-Za-z_\-]{20,}|gh[pousr]_[0-9A-Za-z]{20,}|github_pat_[0-9A-Za-z_]{20,}'),
      '[REDACTED]');
}
