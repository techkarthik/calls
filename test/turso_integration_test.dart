import 'package:flutter_test/flutter_test.dart';
import 'package:uuid/uuid.dart';
import 'package:calls/core/network/turso_client.dart';
import 'package:calls/models/attachment_model.dart';
import 'package:calls/services/auth_service.dart';
import 'package:calls/services/call_service.dart';

void main() {
  group('Turso SQLite Live Database Integration Tests', () {
    late TursoClient client;
    late AuthService authService;
    late CallService callService;
    final uuid = const Uuid();

    setUpAll(() async {
      client = TursoClient();
      await client.initializeSchema();
      authService = AuthService(client);
      callService = CallService(client);
    });

    tearDownAll(() {
      client.close();
    });

    test('Turso database schema initialized and queryable', () async {
      final rows = await client.query('SELECT 1 + 1 AS test_val;');
      expect(rows.isNotEmpty, isTrue);
      expect(rows.first['test_val'], equals(2));
    });

    test('User registration, password verification and login flow', () async {
      final testEmail = 'test_admin_${uuid.v4().substring(0, 8)}@calls.com';
      final testUsername = 'admin_${uuid.v4().substring(0, 8)}';
      const testPassword = 'SecurePassword123!';

      // Register initial or additional user
      final registered = await authService.createUser(
        email: testEmail,
        username: testUsername,
        password: testPassword,
        role: 'admin',
      );

      expect(registered.email, equals(testEmail));
      expect(registered.role, equals('admin'));

      // Login
      final loggedIn = await authService.login(
        identifier: testUsername,
        password: testPassword,
      );

      expect(loggedIn.id, equals(registered.id));
      expect(loggedIn.username, equals(testUsername));

      // Cleanup user
      await authService.deleteUser(registered.id);
    });

    test('Client Call lifecycle: Create -> Messenger Update -> Complete -> Archive', () async {
      final clientName = 'Acme Corp Test ${uuid.v4().substring(0, 6)}';
      final attachment = AttachmentModel(
        id: uuid.v4(),
        fileName: 'contract_spec.pdf',
        fileSize: 1024 * 350,
        fileType: 'pdf',
      );

      // 1. Create Call
      final call = await callService.createCall(
        clientName: clientName,
        requirement: 'Enterprise migration consultation required.',
        assignedUser: 'agent_sarah',
        priority: 'High',
        status: 'Pending',
        attachments: [attachment],
        createdByUsername: 'system_admin',
      );

      expect(call.clientName, equals(clientName));
      expect(call.status, equals('Pending'));
      expect(call.priority, equals('High'));
      expect(call.attachments.length, equals(1));

      // 2. Active calls contains new call
      final activeCalls = await callService.getActiveCalls();
      expect(activeCalls.any((c) => c.id == call.id), isTrue);

      // 3. Add message to activity thread
      final msg = await callService.addCallMessage(
        callId: call.id,
        senderUsername: 'agent_sarah',
        message: 'Spoke with client on phone. Clarified requirement details.',
      );
      expect(msg.message, contains('Clarified requirement details'));

      final updates = await callService.getCallUpdates(call.id);
      expect(updates.length, greaterThanOrEqualTo(2)); // initial creation + new note

      // 4. Update status to 'Completed'
      await callService.updateCallStatus(
        callId: call.id,
        newStatus: 'Completed',
        senderUsername: 'agent_sarah',
        note: 'Contract successfully signed and onboarding scheduled.',
      );

      // 5. Verify call moved out of active and into completed
      final refreshedActive = await callService.getActiveCalls();
      expect(refreshedActive.any((c) => c.id == call.id), isFalse);

      final completedCalls = await callService.getCompletedCalls();
      expect(completedCalls.any((c) => c.id == call.id), isTrue);

      // 6. Cleanup test call
      await callService.deleteCall(call.id);
    });
  });
}
