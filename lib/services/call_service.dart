import 'dart:convert';
import 'package:uuid/uuid.dart';
import '../core/network/turso_client.dart';
import '../models/attachment_model.dart';
import '../models/call_update_model.dart';
import '../models/client_call_model.dart';

class CallService {
  final TursoClient _client;
  final _uuid = const Uuid();

  CallService(this._client);

  /// Retrieves active calls (status != 'Completed') ordered by last update.
  Future<List<ClientCallModel>> getActiveCalls() async {
    final rows = await _client.query(
      '''
      SELECT id, client_name, requirement, assigned_user, priority, status, attachments, created_at, updated_at
      FROM client_calls
      WHERE status != 'Completed'
      ORDER BY 
        CASE priority 
          WHEN 'High' THEN 1 
          WHEN 'Medium' THEN 2 
          WHEN 'Low' THEN 3 
          ELSE 4 
        END ASC,
        updated_at DESC;
      ''',
    );

    return rows.map((r) => ClientCallModel.fromMap(r)).toList();
  }

  /// Retrieves completed calls (status == 'Completed') ordered by completion date.
  Future<List<ClientCallModel>> getCompletedCalls() async {
    final rows = await _client.query(
      '''
      SELECT id, client_name, requirement, assigned_user, priority, status, attachments, created_at, updated_at
      FROM client_calls
      WHERE status = 'Completed'
      ORDER BY updated_at DESC;
      ''',
    );

    return rows.map((r) => ClientCallModel.fromMap(r)).toList();
  }

  /// Retrieves a single call by its ID.
  Future<ClientCallModel?> getCallById(String id) async {
    final rows = await _client.query(
      '''
      SELECT id, client_name, requirement, assigned_user, priority, status, attachments, created_at, updated_at
      FROM client_calls
      WHERE id = ?
      LIMIT 1;
      ''',
      [id],
    );

    if (rows.isEmpty) return null;
    return ClientCallModel.fromMap(rows.first);
  }

  /// Creates a new client call record and logs the initial submission activity.
  Future<ClientCallModel> createCall({
    required String clientName,
    required String requirement,
    required String assignedUser,
    required String priority,
    String status = 'Pending',
    List<AttachmentModel> attachments = const [],
    required String createdByUsername,
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    final attachmentsJson = jsonEncode(attachments.map((a) => a.toMap()).toList());

    await _client.execute(
      '''
      INSERT INTO client_calls (
        id, client_name, requirement, assigned_user, priority, status, attachments, created_at, updated_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        id,
        clientName.trim(),
        requirement.trim(),
        assignedUser.trim(),
        priority,
        status,
        attachmentsJson,
        now.toIso8601String(),
        now.toIso8601String(),
      ],
    );

    // Also record the initial creation in call_updates timeline
    final updateId = _uuid.v4();
    await _client.execute(
      '''
      INSERT INTO call_updates (
        id, call_id, sender_username, message, status_change, attachments, created_at
      )
      VALUES (?, ?, ?, ?, ?, ?, ?);
      ''',
      [
        updateId,
        id,
        createdByUsername,
        'Call created with priority $priority and assigned to $assignedUser.',
        'Initial Status: $status',
        attachmentsJson,
        now.toIso8601String(),
      ],
    );

    return ClientCallModel(
      id: id,
      clientName: clientName.trim(),
      requirement: requirement.trim(),
      assignedUser: assignedUser.trim(),
      priority: priority,
      status: status,
      attachments: attachments,
      createdAt: now,
      updatedAt: now,
    );
  }

  /// Updates the status of a call (e.g. to 'Need More Info', 'Cancelled', 'Completed').
  Future<void> updateCallStatus({
    required String callId,
    required String newStatus,
    required String senderUsername,
    String? note,
  }) async {
    final now = DateTime.now();

    await _client.execute(
      '''
      UPDATE client_calls
      SET status = ?, updated_at = ?
      WHERE id = ?;
      ''',
      [newStatus, now.toIso8601String(), callId],
    );

    // Record timeline update
    final updateId = _uuid.v4();
    final message = note != null && note.trim().isNotEmpty
        ? note.trim()
        : 'Status changed to $newStatus';

    await _client.execute(
      '''
      INSERT INTO call_updates (
        id, call_id, sender_username, message, status_change, attachments, created_at
      )
      VALUES (?, ?, ?, ?, ?, '[]', ?);
      ''',
      [
        updateId,
        callId,
        senderUsername,
        message,
        'Status: $newStatus',
        now.toIso8601String(),
      ],
    );
  }

  /// Adds a follow-up message / update / document to a call thread.
  Future<CallUpdateModel> addCallMessage({
    required String callId,
    required String senderUsername,
    required String message,
    List<AttachmentModel> attachments = const [],
  }) async {
    final id = _uuid.v4();
    final now = DateTime.now();
    final attachmentsJson = jsonEncode(attachments.map((a) => a.toMap()).toList());

    // Insert update record
    await _client.execute(
      '''
      INSERT INTO call_updates (
        id, call_id, sender_username, message, attachments, created_at
      )
      VALUES (?, ?, ?, ?, ?, ?);
      ''',
      [
        id,
        callId,
        senderUsername,
        message.trim(),
        attachmentsJson,
        now.toIso8601String(),
      ],
    );

    // Update client_calls updated_at
    await _client.execute(
      'UPDATE client_calls SET updated_at = ? WHERE id = ?;',
      [now.toIso8601String(), callId],
    );

    return CallUpdateModel(
      id: id,
      callId: callId,
      senderUsername: senderUsername,
      message: message.trim(),
      attachments: attachments,
      createdAt: now,
    );
  }

  /// Reopens a completed call back to Active (Pending).
  Future<void> reopenCall({
    required String callId,
    required String senderUsername,
  }) async {
    await updateCallStatus(
      callId: callId,
      newStatus: 'Pending',
      senderUsername: senderUsername,
      note: 'Call reopened from Completed history.',
    );
  }

  /// Retrieves the complete update / message activity history for a call.
  Future<List<CallUpdateModel>> getCallUpdates(String callId) async {
    final rows = await _client.query(
      '''
      SELECT id, call_id, sender_username, message, status_change, attachments, created_at
      FROM call_updates
      WHERE call_id = ?
      ORDER BY created_at ASC;
      ''',
      [callId],
    );

    return rows.map((r) => CallUpdateModel.fromMap(r)).toList();
  }

  /// Deletes a call record.
  Future<void> deleteCall(String callId) async {
    await _client.execute('DELETE FROM call_updates WHERE call_id = ?;', [callId]);
    await _client.execute('DELETE FROM client_calls WHERE id = ?;', [callId]);
  }

  /// Computes call metrics & statistics.
  Future<Map<String, int>> getCallStats() async {
    final rows = await _client.query(
      '''
      SELECT 
        COUNT(CASE WHEN status != 'Completed' THEN 1 END) as active_count,
        COUNT(CASE WHEN status = 'Completed' THEN 1 END) as completed_count,
        COUNT(CASE WHEN status = 'Pending' THEN 1 END) as pending_count,
        COUNT(CASE WHEN status = 'Need More Info' THEN 1 END) as need_info_count,
        COUNT(CASE WHEN status = 'Cancelled' THEN 1 END) as cancelled_count,
        COUNT(CASE WHEN priority = 'High' AND status != 'Completed' THEN 1 END) as high_priority_count
      FROM client_calls;
      ''',
    );

    if (rows.isEmpty) {
      return {
        'active': 0,
        'completed': 0,
        'pending': 0,
        'need_info': 0,
        'cancelled': 0,
        'high_priority': 0,
      };
    }

    final row = rows.first;
    int parseVal(dynamic v) => (v is num ? v : int.tryParse(v?.toString() ?? '0') ?? 0).toInt();

    return {
      'active': parseVal(row['active_count']),
      'completed': parseVal(row['completed_count']),
      'pending': parseVal(row['pending_count']),
      'need_info': parseVal(row['need_info_count']),
      'cancelled': parseVal(row['cancelled_count']),
      'high_priority': parseVal(row['high_priority_count']),
    };
  }
}
