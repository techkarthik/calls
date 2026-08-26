class AttachmentModel {
  final String id;
  final String fileName;
  final int fileSize;
  final String fileType;
  final String? base64Data;

  AttachmentModel({
    required this.id,
    required this.fileName,
    required this.fileSize,
    required this.fileType,
    this.base64Data,
  });

  factory AttachmentModel.fromMap(Map<String, dynamic> map) {
    return AttachmentModel(
      id: map['id']?.toString() ?? '',
      fileName: map['fileName']?.toString() ?? map['file_name']?.toString() ?? 'attachment',
      fileSize: (map['fileSize'] as num?)?.toInt() ?? (map['file_size'] as num?)?.toInt() ?? 0,
      fileType: map['fileType']?.toString() ?? map['file_type']?.toString() ?? 'file',
      base64Data: map['base64Data']?.toString() ?? map['base64_data']?.toString(),
    );
  }

  Map<String, dynamic> toMap() {
    return {
      'id': id,
      'fileName': fileName,
      'fileSize': fileSize,
      'fileType': fileType,
      if (base64Data != null) 'base64Data': base64Data,
    };
  }
}
