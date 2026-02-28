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
      id: json['_id'] ?? '',
      userId: json['userId'] ?? '',
      workflowId: json['workflowId'] ?? '',
      name: json['name'] ?? '',
      description: json['description'],
      files: (json['files'] as List<dynamic>?)
              ?.map((e) => KBFileModel.fromJson(e))
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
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
      id: json['_id'] ?? '',
      originalname: json['originalname'] ?? '',
      filename: json['filename'] ?? '',
      mimetype: json['mimetype'] ?? '',
      size: json['size'] ?? 0,
      status: json['status'] ?? 'pending',
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      '_id': id,
      'originalname': originalname,
      'filename': filename,
      'mimetype': mimetype,
      'size': size,
      'status': status,
      'createdAt': createdAt.toIso8601String(),
    };
  }
}
