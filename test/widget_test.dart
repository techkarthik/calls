import 'package:flutter_test/flutter_test.dart';
import 'package:calls/models/user_model.dart';
import 'package:calls/models/client_call_model.dart';
import 'package:calls/models/attachment_model.dart';
import 'package:calls/core/utils/hash_helper.dart';
import 'package:calls/core/utils/date_formatter.dart';

void main() {
  group('Security & Password Hashing Tests', () {
    test('Password hash generates consistent salted sha256', () {
      final hash1 = HashHelper.hashPassword('secret123');
      final hash2 = HashHelper.hashPassword('secret123');
      final hashDiff = HashHelper.hashPassword('different_password');

      expect(hash1, equals(hash2));
      expect(hash1, isNot(equals(hashDiff)));
      expect(HashHelper.verifyPassword('secret123', hash1), isTrue);
      expect(HashHelper.verifyPassword('wrongpass', hash1), isFalse);
    });
  });

  group('Model Serialization Tests', () {
    test('UserModel serialization and role checking', () {
      final user = UserModel(
        id: 'u1',
        email: 'admin@calls.com',
        username: 'admin',
        role: 'admin',
        createdAt: DateTime(2026, 8, 26),
      );

      expect(user.isAdmin, isTrue);

      final map = user.toMap();
      final reconstructed = UserModel.fromMap(map);

      expect(reconstructed.id, equals('u1'));
      expect(reconstructed.email, equals('admin@calls.com'));
      expect(reconstructed.username, equals('admin'));
      expect(reconstructed.isAdmin, isTrue);
    });

    test('ClientCallModel serialization with attachments and status', () {
      final attachment = AttachmentModel(
        id: 'a1',
        fileName: 'proposal.pdf',
        fileSize: 1024 * 500,
        fileType: 'pdf',
      );

      final call = ClientCallModel(
        id: 'c1',
        clientName: 'Global Enterprises',
        requirement: 'Urgent ERP system call inquiry',
        assignedUser: 'tech_lead',
        priority: 'High',
        status: 'Pending',
        attachments: [attachment],
        createdAt: DateTime(2026, 8, 26, 10, 30),
        updatedAt: DateTime(2026, 8, 26, 10, 30),
      );

      expect(call.isHighPriority, isTrue);
      expect(call.isCompleted, isFalse);
      expect(call.attachments.length, equals(1));
      expect(call.attachments.first.fileName, equals('proposal.pdf'));

      final map = call.toMap();
      final reconstructed = ClientCallModel.fromMap(map);

      expect(reconstructed.clientName, equals('Global Enterprises'));
      expect(reconstructed.priority, equals('High'));
      expect(reconstructed.attachments.length, equals(1));
      expect(reconstructed.attachments.first.fileName, equals('proposal.pdf'));
    });
  });

  group('Date Formatter Tests', () {
    test('Format WhatsApp time for today', () {
      final now = DateTime.now();
      final formatted = DateFormatter.formatWhatsAppTime(now);
      expect(formatted.isNotEmpty, isTrue);
    });
  });
}
