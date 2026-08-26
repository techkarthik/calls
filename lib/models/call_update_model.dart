import 'dart:convert';
import 'attachment_model.dart';

class CallUpdateModel {
  final String id;
  final String callId;
  final String senderUsername;
  final String message;
  final String? statusChange;
  final List<AttachmentModel> attachments;
  final DateTime createdAt;

  CallUpdateModel({
    required this.id,
    required this.callId,
    required this.senderUsername,
    required this.message,
    this.statusChange,
    required this.attachments,
    required this.createdAt,
  });

  factory CallUpdateModel.fromMap(Map<String, dynamic> map) {
    List<AttachmentModel> parsedAttachments = [];
    final rawAttachments = map['attachments'];
    if (rawAttachments != null && rawAttachments.toString().isNotEmpty) {
      try {
        if (rawAttachments is String) {
          final decoded = jsonDecode(rawAttachments);
          if (decoded is List) {
            parsedAttachments = decoded
                .map((a) => AttachmentModel.fromMap(a as Map<String, dynamic>))
                .toList();
          }
        } else if (rawAttachments is List) {
          parsedAttachments = rawAttachments
              .map((a) => AttachmentModel.fromMap(a as Map<String, dynamic>))
              .toList();
        }
      } catch (_) {}
    }

    return CallUpdateModel(
      id: map['id']?.toString() ?? '',
      callId: map['call_id']?.toString() ?? '',
      senderUsername: map['sender_username']?.toString() ?? '',
      message: map['message']?.toString() ?? '',
      statusChange: map['status_change']?.toString(),
      attachments: parsedAttachments,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'call_id': callId,
      'sender_username': senderUsername,
      'message': message,
      if (statusChange != null) 'status_change': statusChange,
      'attachments': jsonEncode(attachments.map((a) => a.toMap()).toList()),
      'created_at': createdAt.toIso8601String(),
    };
  }
}
