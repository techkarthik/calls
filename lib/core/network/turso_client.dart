import 'dart:convert';
import 'package:flutter/foundation.dart';
import 'package:http/http.dart' as http;
import '../constants/app_config.dart';
import 'turso_exceptions.dart';

/// Client to interact directly with Turso SQLite Cloud Database via LibSQL HTTP v2 Pipeline.
class TursoClient {
  final String _databaseUrl;
  final String _authToken;
  final http.Client _httpClient;

  TursoClient({
    String? databaseUrl,
    String? authToken,
    http.Client? httpClient,
  })  : _databaseUrl = (databaseUrl ?? AppConfig.tursoUrl).replaceAll('libsql://', 'https://'),
        _authToken = authToken ?? AppConfig.tursoToken,
        _httpClient = httpClient ?? http.Client();

  Uri get _pipelineUri {
    final cleanUrl = _databaseUrl.endsWith('/') ? _databaseUrl.substring(0, _databaseUrl.length - 1) : _databaseUrl;
    return Uri.parse('$cleanUrl/v2/pipeline');
  }

  Map<String, String> get _headers => {
        'Authorization': 'Bearer $_authToken',
        'Content-Type': 'application/json',
      };

  /// Serializes a Dart value into Turso LibSQL argument object.
  Map<String, dynamic> _serializeArg(dynamic value) {
    if (value == null) {
      return {'type': 'null'};
    } else if (value is int) {
      return {'type': 'integer', 'value': value.toString()};
    } else if (value is double) {
      return {'type': 'float', 'value': value};
    } else if (value is bool) {
      return {'type': 'integer', 'value': value ? '1' : '0'};
    } else {
      return {'type': 'text', 'value': value.toString()};
    }
  }

  /// Deserializes a Turso row cell value into a Dart object.
  dynamic _deserializeCell(Map<String, dynamic>? cell) {
    if (cell == null) return null;
    final type = cell['type'] as String?;
    final value = cell['value'];

    switch (type) {
      case 'null':
        return null;
      case 'integer':
        return value is int ? value : int.tryParse(value.toString()) ?? value;
      case 'float':
        return value is double ? value : double.tryParse(value.toString()) ?? value;
      case 'text':
        return value?.toString();
      case 'blob':
        return value;
      default:
        return value;
    }
  }

  /// Executes a single SQL query and returns rows as List<Map<String, dynamic>>.
  Future<List<Map<String, dynamic>>> query(String sql, [List<dynamic>? args]) async {
    final payload = {
      'requests': [
        {
          'type': 'execute',
          'stmt': {
            'sql': sql,
            if (args != null && args.isNotEmpty) 'args': args.map(_serializeArg).toList(),
          },
        },
        {'type': 'close'},
      ],
    };

    try {
      final response = await _httpClient.post(
        _pipelineUri,
        headers: _headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        throw TursoException(
          'Failed to execute query (HTTP ${response.statusCode}): ${response.body}',
          statusCode: response.statusCode,
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return [];

      final firstResult = results[0] as Map<String, dynamic>;
      if (firstResult['type'] == 'error') {
        final error = firstResult['error']?['message'] ?? 'Unknown database error';
        throw TursoException(error);
      }

      final execResult = firstResult['response']?['result'] as Map<String, dynamic>?;
      if (execResult == null) return [];

      final cols = (execResult['cols'] as List<dynamic>?)
              ?.map((c) => (c as Map<String, dynamic>)['name'] as String)
              .toList() ??
          [];

      final rawRows = execResult['rows'] as List<dynamic>? ?? [];
      final List<Map<String, dynamic>> rows = [];

      for (final rawRow in rawRows) {
        final rowList = rawRow as List<dynamic>;
        final Map<String, dynamic> rowMap = {};
        for (int i = 0; i < cols.length && i < rowList.length; i++) {
          final cell = rowList[i] as Map<String, dynamic>?;
          rowMap[cols[i]] = _deserializeCell(cell);
        }
        rows.add(rowMap);
      }

      return rows;
    } catch (e) {
      if (e is TursoException) rethrow;
      debugPrint('Turso query error: $e');
      throw TursoException('Database connection failed: $e');
    }
  }

  /// Executes an INSERT / UPDATE / DELETE statement and returns affected rows count.
  Future<int> execute(String sql, [List<dynamic>? args]) async {
    final payload = {
      'requests': [
        {
          'type': 'execute',
          'stmt': {
            'sql': sql,
            if (args != null && args.isNotEmpty) 'args': args.map(_serializeArg).toList(),
          },
        },
        {'type': 'close'},
      ],
    };

    try {
      final response = await _httpClient.post(
        _pipelineUri,
        headers: _headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        throw TursoException(
          'Failed to execute statement (HTTP ${response.statusCode}): ${response.body}',
          statusCode: response.statusCode,
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>?;
      if (results == null || results.isEmpty) return 0;

      final firstResult = results[0] as Map<String, dynamic>;
      if (firstResult['type'] == 'error') {
        final error = firstResult['error']?['message'] ?? 'Unknown database error';
        throw TursoException(error);
      }

      final execResult = firstResult['response']?['result'] as Map<String, dynamic>?;
      if (execResult == null) return 0;

      return execResult['affected_row_count'] as int? ?? 0;
    } catch (e) {
      if (e is TursoException) rethrow;
      debugPrint('Turso execute error: $e');
      throw TursoException('Database statement failed: $e');
    }
  }

  /// Executes multiple SQL statements in a single atomic batch pipeline request.
  Future<void> batch(List<String> statements) async {
    final requests = <Map<String, dynamic>>[];
    for (final sql in statements) {
      requests.add({
        'type': 'execute',
        'stmt': {'sql': sql},
      });
    }
    requests.add({'type': 'close'});

    final payload = {'requests': requests};

    try {
      final response = await _httpClient.post(
        _pipelineUri,
        headers: _headers,
        body: jsonEncode(payload),
      );

      if (response.statusCode != 200) {
        throw TursoException(
          'Failed batch execution (HTTP ${response.statusCode}): ${response.body}',
          statusCode: response.statusCode,
        );
      }

      final data = jsonDecode(response.body) as Map<String, dynamic>;
      final results = data['results'] as List<dynamic>? ?? [];

      for (final result in results) {
        if (result is Map<String, dynamic> && result['type'] == 'error') {
          final error = result['error']?['message'] ?? 'Error in batch execution';
          throw TursoException(error);
        }
      }
    } catch (e) {
      if (e is TursoException) rethrow;
      debugPrint('Turso batch error: $e');
      throw TursoException('Batch database execution failed: $e');
    }
  }

  /// Initializes the SQLite tables and indexes in Turso.
  Future<void> initializeSchema() async {
    final createUsersTable = '''
      CREATE TABLE IF NOT EXISTS users (
        id TEXT PRIMARY KEY,
        email TEXT UNIQUE NOT NULL,
        username TEXT UNIQUE NOT NULL,
        password_hash TEXT NOT NULL,
        role TEXT NOT NULL DEFAULT 'user',
        created_at TEXT NOT NULL
      );
    ''';

    final createClientCallsTable = '''
      CREATE TABLE IF NOT EXISTS client_calls (
        id TEXT PRIMARY KEY,
        client_name TEXT NOT NULL,
        requirement TEXT NOT NULL,
        assigned_user TEXT NOT NULL,
        priority TEXT NOT NULL,
        status TEXT NOT NULL DEFAULT 'Pending',
        attachments TEXT,
        created_at TEXT NOT NULL,
        updated_at TEXT NOT NULL
      );
    ''';

    final createCallUpdatesTable = '''
      CREATE TABLE IF NOT EXISTS call_updates (
        id TEXT PRIMARY KEY,
        call_id TEXT NOT NULL,
        sender_username TEXT NOT NULL,
        message TEXT NOT NULL,
        status_change TEXT,
        attachments TEXT,
        created_at TEXT NOT NULL,
        FOREIGN KEY (call_id) REFERENCES client_calls (id) ON DELETE CASCADE
      );
    ''';

    final createIndexes = [
      'CREATE INDEX IF NOT EXISTS idx_users_username ON users(username);',
      'CREATE INDEX IF NOT EXISTS idx_users_email ON users(email);',
      'CREATE INDEX IF NOT EXISTS idx_calls_status ON client_calls(status);',
      'CREATE INDEX IF NOT EXISTS idx_calls_assigned ON client_calls(assigned_user);',
      'CREATE INDEX IF NOT EXISTS idx_calls_priority ON client_calls(priority);',
      'CREATE INDEX IF NOT EXISTS idx_updates_call ON call_updates(call_id);',
    ];

    await batch([
      createUsersTable,
      createClientCallsTable,
      createCallUpdatesTable,
      ...createIndexes,
    ]);

    debugPrint('Turso schema initialized successfully.');
  }

  void close() {
    _httpClient.close();
  }
}
