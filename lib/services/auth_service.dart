import 'package:uuid/uuid.dart';
import '../core/network/turso_client.dart';
import '../core/network/turso_exceptions.dart';
import '../core/utils/hash_helper.dart';
import '../models/user_model.dart';

class AuthService {
  final TursoClient _client;
  final _uuid = const Uuid();

  AuthService(this._client);

  /// Checks if any admin user exists in the database.
  Future<bool> hasAnyAdmin() async {
    try {
      final rows = await _client.query(
        "SELECT COUNT(*) as count FROM users WHERE LOWER(role) = 'admin';",
      );
      if (rows.isNotEmpty) {
        final count = rows.first['count'];
        final numVal = count is num ? count : int.tryParse(count.toString()) ?? 0;
        return numVal > 0;
      }
      return false;
    } catch (_) {
      return false;
    }
  }

  /// Checks if total users count in database is 0.
  Future<bool> isDatabaseEmpty() async {
    try {
      final rows = await _client.query('SELECT COUNT(*) as count FROM users;');
      if (rows.isNotEmpty) {
        final count = rows.first['count'];
        final numVal = count is num ? count : int.tryParse(count.toString()) ?? 0;
        return numVal == 0;
      }
      return true;
    } catch (_) {
      return true;
    }
  }

  /// Registers the initial Admin account.
  Future<UserModel> registerInitialAdmin({
    required String email,
    required String username,
    required String password,
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim();

    if (cleanEmail.isEmpty || cleanUsername.isEmpty || password.isEmpty) {
      throw TursoException('All fields are required.');
    }

    if (!cleanEmail.contains('@') || !cleanEmail.contains('.')) {
      throw TursoException('Please enter a valid email address.');
    }

    if (password.length < 6) {
      throw TursoException('Password must be at least 6 characters.');
    }

    // Check if username or email already exists
    final existing = await _client.query(
      'SELECT id FROM users WHERE LOWER(email) = ? OR LOWER(username) = ?;',
      [cleanEmail, cleanUsername.toLowerCase()],
    );

    if (existing.isNotEmpty) {
      throw TursoException('A user with this email or username already exists.');
    }

    final id = _uuid.v4();
    final passwordHash = HashHelper.hashPassword(password);
    final now = DateTime.now();

    await _client.execute(
      '''
      INSERT INTO users (id, email, username, password_hash, role, created_at)
      VALUES (?, ?, ?, ?, 'admin', ?);
      ''',
      [id, cleanEmail, cleanUsername, passwordHash, now.toIso8601String()],
    );

    return UserModel(
      id: id,
      email: cleanEmail,
      username: cleanUsername,
      role: 'admin',
      createdAt: now,
    );
  }

  /// Authenticates a user with username/email and password.
  Future<UserModel> login({
    required String identifier, // username or email
    required String password,
  }) async {
    final cleanIdentifier = identifier.trim();

    if (cleanIdentifier.isEmpty || password.isEmpty) {
      throw TursoException('Please enter username/email and password.');
    }

    final rows = await _client.query(
      '''
      SELECT id, email, username, password_hash, role, created_at
      FROM users
      WHERE LOWER(username) = ? OR LOWER(email) = ?
      LIMIT 1;
      ''',
      [cleanIdentifier.toLowerCase(), cleanIdentifier.toLowerCase()],
    );

    if (rows.isEmpty) {
      throw TursoException('Invalid username or password.');
    }

    final row = rows.first;
    final storedHash = row['password_hash']?.toString() ?? '';

    if (!HashHelper.verifyPassword(password, storedHash)) {
      throw TursoException('Invalid username or password.');
    }

    return UserModel.fromMap(row);
  }

  /// Admin creates a standard user account or additional admin.
  Future<UserModel> createUser({
    required String email,
    required String username,
    required String password,
    String role = 'user',
  }) async {
    final cleanEmail = email.trim().toLowerCase();
    final cleanUsername = username.trim();

    if (cleanEmail.isEmpty || cleanUsername.isEmpty || password.isEmpty) {
      throw TursoException('All fields are required.');
    }

    if (password.length < 6) {
      throw TursoException('Password must be at least 6 characters.');
    }

    final existing = await _client.query(
      'SELECT id FROM users WHERE LOWER(email) = ? OR LOWER(username) = ?;',
      [cleanEmail, cleanUsername.toLowerCase()],
    );

    if (existing.isNotEmpty) {
      throw TursoException('A user with this email or username already exists.');
    }

    final id = _uuid.v4();
    final passwordHash = HashHelper.hashPassword(password);
    final now = DateTime.now();

    await _client.execute(
      '''
      INSERT INTO users (id, email, username, password_hash, role, created_at)
      VALUES (?, ?, ?, ?, ?, ?);
      ''',
      [id, cleanEmail, cleanUsername, passwordHash, role.toLowerCase(), now.toIso8601String()],
    );

    return UserModel(
      id: id,
      email: cleanEmail,
      username: cleanUsername,
      role: role.toLowerCase(),
      createdAt: now,
    );
  }

  /// Admin promotes a user to Admin by email or username.
  Future<void> promoteToAdmin(String emailOrUsername) async {
    final clean = emailOrUsername.trim().toLowerCase();

    final rows = await _client.query(
      'SELECT id, role FROM users WHERE LOWER(email) = ? OR LOWER(username) = ?;',
      [clean, clean],
    );

    if (rows.isEmpty) {
      throw TursoException('User not found with email/username: $emailOrUsername');
    }

    await _client.execute(
      "UPDATE users SET role = 'admin' WHERE LOWER(email) = ? OR LOWER(username) = ?;",
      [clean, clean],
    );
  }

  /// Retrieves all registered users.
  Future<List<UserModel>> getAllUsers() async {
    final rows = await _client.query(
      'SELECT id, email, username, role, created_at FROM users ORDER BY username ASC;',
    );

    return rows.map((r) => UserModel.fromMap(r)).toList();
  }

  /// Admin removes a user.
  Future<void> deleteUser(String userId) async {
    await _client.execute('DELETE FROM users WHERE id = ?;', [userId]);
  }
}
