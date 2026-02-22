/// Modèle représentant un workflow
class WorkflowModel {
  final String id;
  final String name;
  final String triggerType;
  final bool isActive;
  final DateTime? lastRunAt;
  final DateTime createdAt;
  final String? templateId;
  final String n8nWorkflowId;

  WorkflowModel({
    required this.id,
    required this.name,
    required this.triggerType,
    required this.isActive,
    this.lastRunAt,
    required this.createdAt,
    this.templateId,
    required this.n8nWorkflowId,
  });

  factory WorkflowModel.fromJson(Map<String, dynamic> json) {
    return WorkflowModel(
      id: json['_id'] ?? json['id'] ?? '',
      name: json['name'] ?? 'Unnamed Workflow',
      triggerType: json['triggerType'] ?? 'manual',
      isActive: json['isActive'] ?? false,
      lastRunAt: json['lastRunAt'] != null
          ? DateTime.parse(json['lastRunAt'])
          : null,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'])
          : DateTime.now(),
      templateId: json['templateId'],
      n8nWorkflowId: json['n8nWorkflowId'] ?? '',
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'triggerType': triggerType,
      'isActive': isActive,
      'lastRunAt': lastRunAt?.toIso8601String(),
      'createdAt': createdAt.toIso8601String(),
      'templateId': templateId,
      'n8nWorkflowId': n8nWorkflowId,
    };
  }

  WorkflowModel copyWith({
    String? name,
    bool? isActive,
    DateTime? lastRunAt,
  }) {
    return WorkflowModel(
      id: id,
      name: name ?? this.name,
      triggerType: triggerType,
      isActive: isActive ?? this.isActive,
      lastRunAt: lastRunAt ?? this.lastRunAt,
      createdAt: createdAt,
      templateId: templateId,
      n8nWorkflowId: n8nWorkflowId,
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
      stoppedAt: json['stoppedAt'] != null
          ? DateTime.parse(json['stoppedAt'])
          : null,
      mode: json['mode'] ?? 'webhook',
    );
  }

  bool get isSuccess => status.toLowerCase() == 'success';
}
