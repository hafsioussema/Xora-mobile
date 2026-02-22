/// Model for a saved/generated contract from the history
class ContractHistory {
  final String id;
  final String contractName;
  final String userPrompt;
  final String? solidityCode;
  final bool success;
  final String status; // draft, validated, deployed, archived
  final int? totalIterations;
  final DateTime createdAt;
  final DateTime updatedAt;
  final String? deploymentNetwork;
  final String? deploymentAddress;
  final String? deploymentHash;
  final List<String> tags;

  ContractHistory({
    required this.id,
    required this.contractName,
    required this.userPrompt,
    this.solidityCode,
    this.success = false,
    this.status = 'draft',
    this.totalIterations,
    required this.createdAt,
    required this.updatedAt,
    this.deploymentNetwork,
    this.deploymentAddress,
    this.deploymentHash,
    this.tags = const [],
  });

  factory ContractHistory.fromJson(Map<String, dynamic> json) {
    return ContractHistory(
      id: json['_id']?.toString() ?? json['id']?.toString() ?? '',
      contractName: json['contractName'] as String? ?? 'Unnamed Contract',
      userPrompt: json['userPrompt'] as String? ?? '',
      solidityCode: json['solidityCode'] as String?,
      success: json['success'] as bool? ?? false,
      status: json['status'] as String? ?? 'draft',
      totalIterations: json['totalIterations'] as int?,
      createdAt: json['createdAt'] != null
          ? DateTime.parse(json['createdAt'] as String)
          : DateTime.now(),
      updatedAt: json['updatedAt'] != null
          ? DateTime.parse(json['updatedAt'] as String)
          : DateTime.now(),
      deploymentNetwork: json['deploymentNetwork'] as String?,
      deploymentAddress: json['deploymentAddress'] as String?,
      deploymentHash: json['deploymentHash'] as String?,
      tags: (json['tags'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
    );
  }

  Map<String, dynamic> toJson() => {
        '_id': id,
        'contractName': contractName,
        'userPrompt': userPrompt,
        'solidityCode': solidityCode,
        'success': success,
        'status': status,
        'totalIterations': totalIterations,
        'createdAt': createdAt.toIso8601String(),
        'updatedAt': updatedAt.toIso8601String(),
        'deploymentNetwork': deploymentNetwork,
        'deploymentAddress': deploymentAddress,
        'deploymentHash': deploymentHash,
        'tags': tags,
      };
}

/// Stats for the dashboard
class ContractStats {
  final int total;
  final int successful;
  final int deployed;
  final Map<String, int> byNetwork;

  ContractStats({
    this.total = 0,
    this.successful = 0,
    this.deployed = 0,
    this.byNetwork = const {},
  });

  factory ContractStats.fromJson(Map<String, dynamic> json) {
    return ContractStats(
      total: json['total'] as int? ?? 0,
      successful: json['successful'] as int? ?? 0,
      deployed: json['deployed'] as int? ?? 0,
      byNetwork: (json['byNetwork'] as Map<String, dynamic>?)
              ?.map((k, v) => MapEntry(k, v as int)) ??
          {},
    );
  }
}
