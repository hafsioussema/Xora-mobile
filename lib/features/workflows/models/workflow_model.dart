/// Modèle représentant un workflow.
class WorkflowModel {
  final String id;
  final String name;
  final String description;
  final String triggerType;
  final bool isActive;
  final bool n8nActive;
  final DateTime? lastRunAt;
  final DateTime createdAt;
  final String? templateId;
  final String n8nWorkflowId;
  final String? webhookConfigStatus;
  final Map<String, dynamic> metadata;
  final Map<String, dynamic>? n8nWorkflowJson;

  WorkflowModel({
    required this.id,
    required this.name,
    required this.description,
    required this.triggerType,
    required this.isActive,
    required this.n8nActive,
    this.lastRunAt,
    required this.createdAt,
    this.templateId,
    required this.n8nWorkflowId,
    this.webhookConfigStatus,
    this.metadata = const {},
    this.n8nWorkflowJson,
  });

  factory WorkflowModel.fromJson(Map<String, dynamic> json) {
    final rawMeta = json['metadata'];
    final rawWorkflowJson = json['n8nWorkflowJson'];

    return WorkflowModel(
      id: (json['_id'] ?? json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed Workflow').toString(),
      description: (json['description'] ?? '').toString(),
      triggerType: (json['triggerType'] ?? 'manual').toString(),
      isActive: json['isActive'] == true,
      n8nActive: json['n8nActive'] == true,
      lastRunAt: json['lastRunAt'] != null
          ? DateTime.tryParse(json['lastRunAt'].toString())
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.tryParse(json['createdAt'].toString()) ?? DateTime.now()
          : DateTime.now(),
      templateId:
          json['templateId'] != null ? json['templateId'].toString() : null,
      n8nWorkflowId: (json['n8nWorkflowId'] ?? '').toString(),
      webhookConfigStatus: json['webhookConfigStatus']?.toString(),
      metadata: rawMeta is Map<String, dynamic>
          ? rawMeta
          : (rawMeta is Map ? Map<String, dynamic>.from(rawMeta) : {}),
      n8nWorkflowJson: rawWorkflowJson is Map<String, dynamic>
          ? rawWorkflowJson
          : (rawWorkflowJson is Map
              ? Map<String, dynamic>.from(rawWorkflowJson)
              : null),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'description': description,
      'triggerType': triggerType,
      'isActive': isActive,
      'n8nActive': n8nActive,
      'lastRunAt': lastRunAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'templateId': templateId,
      'n8nWorkflowId': n8nWorkflowId,
      'webhookConfigStatus': webhookConfigStatus,
      'metadata': metadata,
      'n8nWorkflowJson': n8nWorkflowJson,
    };
  }

  WorkflowModel copyWith({
    String? name,
    String? description,
    String? triggerType,
    bool? isActive,
    bool? n8nActive,
    DateTime? lastRunAt,
    String? templateId,
    String? n8nWorkflowId,
    String? webhookConfigStatus,
    Map<String, dynamic>? metadata,
    Map<String, dynamic>? n8nWorkflowJson,
  }) {
    return WorkflowModel(
      id: id,
      name: name ?? this.name,
      description: description ?? this.description,
      triggerType: triggerType ?? this.triggerType,
      isActive: isActive ?? this.isActive,
      n8nActive: n8nActive ?? this.n8nActive,
      lastRunAt: lastRunAt ?? this.lastRunAt,
      createdAt: createdAt,
      templateId: templateId ?? this.templateId,
      n8nWorkflowId: n8nWorkflowId ?? this.n8nWorkflowId,
      webhookConfigStatus: webhookConfigStatus ?? this.webhookConfigStatus,
      metadata: metadata ?? this.metadata,
      n8nWorkflowJson: n8nWorkflowJson ?? this.n8nWorkflowJson,
    );
  }

  String? get discordInviteUrl => metadata['_inviteUrl']?.toString();

  String? get webhookId => metadata['WEBHOOK_ID']?.toString();

  bool get hasPreviewNodes {
    final nodes = n8nWorkflowJson?['nodes'];
    return nodes is List && nodes.isNotEmpty;
  }
}

class WorkflowVersionModel {
  final String id;
  final int versionNumber;
  final String message;
  final String author;
  final String type;
  final DateTime createdAt;
  final bool isCurrent;
  final int nodesAdded;
  final int nodesRemoved;
  final int connectionsChanged;

  WorkflowVersionModel({
    required this.id,
    required this.versionNumber,
    required this.message,
    required this.author,
    required this.type,
    required this.createdAt,
    required this.isCurrent,
    required this.nodesAdded,
    required this.nodesRemoved,
    required this.connectionsChanged,
  });

  factory WorkflowVersionModel.fromJson(Map<String, dynamic> json) {
    final changes = json['changes'];
    final changeMap = changes is Map<String, dynamic>
        ? changes
        : (changes is Map ? Map<String, dynamic>.from(changes) : {});

    return WorkflowVersionModel(
      id: (json['id'] ?? '').toString(),
      versionNumber: (json['versionNumber'] as num?)?.toInt() ?? 0,
      message: (json['message'] ?? '').toString(),
      author: (json['author'] ?? '').toString(),
      type: (json['type'] ?? 'minor').toString(),
      createdAt: DateTime.tryParse((json['createdAt'] ?? '').toString()) ??
          DateTime.now(),
      isCurrent: json['isCurrent'] == true,
      nodesAdded: (changeMap['nodesAdded'] as num?)?.toInt() ?? 0,
      nodesRemoved: (changeMap['nodesRemoved'] as num?)?.toInt() ?? 0,
      connectionsChanged:
          (changeMap['connectionsChanged'] as num?)?.toInt() ?? 0,
    );
  }
}

class N8nCredentialModel {
  final String id;
  final String name;
  final String type;

  N8nCredentialModel({
    required this.id,
    required this.name,
    required this.type,
  });

  factory N8nCredentialModel.fromJson(Map<String, dynamic> json) {
    return N8nCredentialModel(
      id: (json['id'] ?? '').toString(),
      name: (json['name'] ?? 'Unnamed credential').toString(),
      type: (json['type'] ?? 'unknown').toString(),
    );
  }
}

/// Modèle pour les statistiques d'un workflow.
/// Maps to backend response from GET /workflows/:id/stats
/// Backend returns: { total, success, failed, successRate, avgLatency, errorCount,
///                    executionTrends, lastRun, status }
class WorkflowStatsModel {
  final int totalExecutions;
  final int successCount;
  final int successRate;
  final double avgLatencySeconds;
  final int errorCount;
  final List<ExecutionTrendPoint> executionTrends;
  final String? lastRun;

  WorkflowStatsModel({
    required this.totalExecutions,
    required this.successCount,
    required this.successRate,
    this.avgLatencySeconds = 0.0,
    this.errorCount = 0,
    required this.executionTrends,
    this.lastRun,
  });

  factory WorkflowStatsModel.fromJson(Map<String, dynamic> json) {
    // Parse avgLatency: can be a number or a string like "547ms" / "2.4s"
    double parsedLatency = 0.0;
    final rawLatency = json['avgLatency'];
    if (rawLatency is num) {
      parsedLatency = rawLatency.toDouble();
    } else if (rawLatency is String) {
      final cleaned = rawLatency.replaceAll(RegExp(r'[^0-9.]'), '');
      parsedLatency = double.tryParse(cleaned) ?? 0.0;
      // If it was in ms, convert to seconds
      if (rawLatency.contains('ms')) {
        parsedLatency = parsedLatency / 1000;
      }
    }

    // Parse successRate: can be "96.67%" or a number
    int parsedRate = 0;
    final rawRate = json['successRate'];
    if (rawRate is num) {
      parsedRate = rawRate.toInt();
    } else if (rawRate is String) {
      final cleaned = rawRate.replaceAll(RegExp(r'[^0-9.]'), '');
      parsedRate = double.tryParse(cleaned)?.toInt() ?? 0;
    }

    return WorkflowStatsModel(
      // Backend uses "total" not "totalExecutions"
      totalExecutions: json['total'] ?? json['totalExecutions'] ?? 0,
      successCount: json['success'] ?? 0,
      successRate: parsedRate,
      avgLatencySeconds: parsedLatency,
      errorCount: json['errorCount'] ?? json['failed'] ?? 0,
      // Backend uses "executionTrends" not "executionVolume"
      executionTrends: (json['executionTrends'] as List<dynamic>?)
              ?.map((e) => ExecutionTrendPoint.fromJson(e))
              .toList() ??
          [],
      lastRun: json['lastRun'],
    );
  }
}

/// A single point in the execution trends chart.
/// Backend returns: { timestamp, label, count }
class ExecutionTrendPoint {
  final String timestamp;
  final String label;
  final int count;

  ExecutionTrendPoint({
    required this.timestamp,
    required this.label,
    required this.count,
  });

  factory ExecutionTrendPoint.fromJson(Map<String, dynamic> json) {
    return ExecutionTrendPoint(
      timestamp: json['timestamp'] ?? '',
      label: json['label'] ?? '',
      count: json['count'] ?? 0,
    );
  }
}

/// Modèle pour une exécution individuelle.
/// Maps to items from GET /workflows/:id/executions
class ExecutionHistoryModel {
  final String id;
  final String status; // 'success', 'error', 'running'
  final DateTime startedAt;
  final DateTime? stoppedAt;
  final String mode;

  ExecutionHistoryModel({
    required this.id,
    required this.status,
    required this.startedAt,
    this.stoppedAt,
    this.mode = 'webhook',
  });

  factory ExecutionHistoryModel.fromJson(Map<String, dynamic> json) {
    return ExecutionHistoryModel(
      id: (json['id'] ?? json['_id'] ?? '').toString(),
      status: json['status'] ?? 'unknown',
      startedAt: json['startedAt'] != null
          ? DateTime.parse(json['startedAt'])
          : DateTime.now(),
      stoppedAt:
          json['stoppedAt'] != null ? DateTime.parse(json['stoppedAt']) : null,
      mode: json['mode'] ?? 'webhook',
    );
  }

  bool get isSuccess => status.toLowerCase() == 'success';
}
