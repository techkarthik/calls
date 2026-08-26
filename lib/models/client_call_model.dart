import 'dart:convert';
import 'attachment_model.dart';

class ClientCallModel {
  final String id;
  final String clientName;
  final String requirement;
  final String assignedUser;
  final String priority; // 'High', 'Medium', 'Low'
  final String status; // 'Pending', 'Need More Info', 'Cancelled', 'Completed'
  final List<AttachmentModel> attachments;
  final DateTime createdAt;
  final DateTime updatedAt;

  ClientCallModel({
    required this.id,
    required this.clientName,
    required this.requirement,
    required this.assignedUser,
    required this.priority,
    required this.status,
    required this.attachments,
    required this.createdAt,
    required this.updatedAt,
  });

  bool get isCompleted => status.toLowerCase() == 'completed';
  bool get isHighPriority => priority.toLowerCase() == 'high';

  factory ClientCallModel.fromMap(Map<String, dynamic> map) {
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

    return ClientCallModel(
      id: map['id']?.toString() ?? '',
      clientName: map['client_name']?.toString() ?? '',
      requirement: map['requirement']?.toString() ?? '',
      assignedUser: map['assigned_user']?.toString() ?? '',
      priority: map['priority']?.toString() ?? 'Medium',
      status: map['status']?.toString() ?? 'Pending',
      attachments: parsedAttachments,
      createdAt: map['created_at'] != null
          ? DateTime.tryParse(map['created_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
      updatedAt: map['updated_at'] != null
          ? DateTime.tryParse(map['updated_at'].toString()) ?? DateTime.now()
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'client_name': clientName,
      'requirement': requirement,
      'assigned_user': assignedUser,
      'priority': priority,
      'status': status,
      'attachments': jsonEncode(attachments.map((a) => a.toMap()).toList()),
      'created_at': createdAt.toIso8601String(),
      'updated_at': updatedAt.toIso8601String(),
    };
  }

  ClientCallModel copyWith({
    String? id,
    String? clientName,
    String? requirement,
    String? assignedUser,
    String? priority,
    String? status,
    List<AttachmentModel>? attachments,
    DateTime? createdAt,
    DateTime? updatedAt,
  }) {
    return ClientCallModel(
      id: id ?? this.id,
      clientName: clientName ?? this.clientName,
      requirement: requirement ?? this.requirement,
      assignedUser: assignedUser ?? this.assignedUser,
      priority: priority ?? this.priority,
      status: status ?? this.status,
      attachments: attachments ?? this.attachments,
      createdAt: createdAt ?? this.createdAt,
      updatedAt: updatedAt ?? this.updatedAt,
    );
  }
}
