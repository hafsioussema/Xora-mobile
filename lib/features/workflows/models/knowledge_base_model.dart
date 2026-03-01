class KnowledgeBaseModel {
  final String id;
  final String userId;
  final String workflowId;
  final String name;
  final String? description;
  final List<KBFileModel> files;

  KnowledgeBaseModel({
    required this.id,
    required this.userId,
    required this.workflowId,
    required this.name,
    this.description,
    required this.files,
  });

  factory KnowledgeBaseModel.fromJson(Map<String, dynamic> json) {
    return KnowledgeBaseModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      userId: json['userId']?.toString() ?? '',
      workflowId: json['workflowId']?.toString() ?? '',
      name: json['name']?.toString() ?? '',
      description: json['description']?.toString(),
      files: (json['files'] as List<dynamic>?)
              ?.map((e) => KBFileModel.fromJson(Map<String, dynamic>.from(e as Map)))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'userId': userId,
      'workflowId': workflowId,
      'name': name,
      'description': description,
      'files': files.map((e) => e.toJson()).toList(),
    };
  }
}

class KBFileModel {
  final String id;
  final String originalname;
  final String filename;
  final String mimetype;
  final int size;
  final String status;
  final DateTime createdAt;

  KBFileModel({
    required this.id,
    required this.originalname,
    required this.filename,
    required this.mimetype,
    required this.size,
    required this.status,
    required this.createdAt,
  });

  factory KBFileModel.fromJson(Map<String, dynamic> json) {
    return KBFileModel(
      id: json['id']?.toString() ?? json['_id']?.toString() ?? '',
      originalname: json['originalName']?.toString() ?? json['originalname']?.toString() ?? '',
      filename: json['filename']?.toString() ?? '',
      mimetype: json['mimeType']?.toString() ?? json['mimetype']?.toString() ?? '',
      size: (json['size'] ?? 0).toInt(),
      status: json['status']?.toString() ?? 'active',
      createdAt: _parseDate(json['uploadedAt'] ?? json['createdAt']),
    );
  }

  static DateTime _parseDate(dynamic date) {
    if (date == null) return DateTime.now();
    if (date is DateTime) return date;
    if (date is String && date.isNotEmpty) {
      try {
        return DateTime.parse(date);
      } catch (_) {
        return DateTime.now();
      }
    }
    return DateTime.now();
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'originalName': originalname,
      'filename': filename,
      'mimeType': mimetype,
      'size': size,
      'status': status,
      'uploadedAt': createdAt.toIso8601String(),
    };
  }
}
