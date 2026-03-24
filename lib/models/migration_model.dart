/// Models for Cross-Chain Smart Contract Migration
/// Mirrors the web frontend types from lib/api/migration.ts

// ── Blockchain Ecosystem Types ──

enum BlockchainEcosystem {
  ethereum,
  hedera,
  solana,
  aptos,
  sui,
  starknet,
  algorand,
  polygon,
  bsc,
  avalanche,
  tron,
  near,
  cosmos,
  polkadot,
  cardano,
  ton;

  String get displayName {
    switch (this) {
      case ethereum: return 'Ethereum';
      case hedera: return 'Hedera';
      case solana: return 'Solana';
      case aptos: return 'Aptos';
      case sui: return 'Sui';
      case starknet: return 'StarkNet';
      case algorand: return 'Algorand';
      case polygon: return 'Polygon';
      case bsc: return 'BNB Chain';
      case avalanche: return 'Avalanche';
      case tron: return 'TRON';
      case near: return 'NEAR';
      case cosmos: return 'Cosmos';
      case polkadot: return 'Polkadot';
      case cardano: return 'Cardano';
      case ton: return 'TON';
    }
  }

  String get icon {
    switch (this) {
      case ethereum: return '⟠';
      case hedera: return 'ℏ';
      case solana: return '◎';
      case aptos: return '🅰';
      case sui: return '🌊';
      case starknet: return '⬡';
      case algorand: return 'Ⱥ';
      case polygon: return '⬡';
      case bsc: return '🔶';
      case avalanche: return '🔺';
      case tron: return '⚡';
      case near: return 'Ⓝ';
      case cosmos: return '⚛';
      case polkadot: return '●';
      case cardano: return '₳';
      case ton: return '💎';
    }
  }

  String get language {
    switch (this) {
      case ethereum: return 'solidity';
      case hedera: return 'solidity';
      case polygon: return 'solidity';
      case bsc: return 'solidity';
      case avalanche: return 'solidity';
      case tron: return 'solidity';
      case solana: return 'rust';
      case near: return 'rust';
      case cosmos: return 'rust';
      case aptos: return 'move';
      case sui: return 'move';
      case starknet: return 'cairo';
      case algorand: return 'teal';
      case polkadot: return 'ink';
      case cardano: return 'plutus';
      case ton: return 'func';
    }
  }

  String get vmType {
    switch (this) {
      case ethereum: return 'EVM';
      case hedera: return 'EVM';
      case polygon: return 'EVM';
      case bsc: return 'EVM';
      case avalanche: return 'EVM';
      case tron: return 'EVM';
      case solana: return 'SVM';
      case near: return 'WASM';
      case cosmos: return 'CosmWasm';
      case aptos: return 'MoveVM';
      case sui: return 'MoveVM';
      case starknet: return 'CairoVM';
      case algorand: return 'AVM';
      case polkadot: return 'WASM';
      case cardano: return 'EUTXO';
      case ton: return 'TVM';
    }
  }

  int get colorValue {
    switch (this) {
      case ethereum: return 0xFF627EEA;
      case hedera: return 0xFF00ECBD;
      case polygon: return 0xFF8247E5;
      case bsc: return 0xFFF0B90B;
      case avalanche: return 0xFFE84142;
      case tron: return 0xFFFF0013;
      case solana: return 0xFF9945FF;
      case near: return 0xFF00C08B;
      case cosmos: return 0xFF2E3148;
      case aptos: return 0xFF2DD8A3;
      case sui: return 0xFF6FBCF0;
      case starknet: return 0xFFFF4F00;
      case algorand: return 0xFF808080;
      case polkadot: return 0xFFE6007A;
      case cardano: return 0xFF0033AD;
      case ton: return 0xFF0098EA;
    }
  }
}

// ── Chain categories for display ──
class ChainCategory {
  final String label;
  final int color;
  final List<BlockchainEcosystem> chains;

  const ChainCategory({required this.label, required this.color, required this.chains});

  static const List<ChainCategory> all = [
    ChainCategory(
      label: 'EVM Chains',
      color: 0xFF627EEA,
      chains: [BlockchainEcosystem.ethereum, BlockchainEcosystem.hedera, BlockchainEcosystem.polygon, BlockchainEcosystem.bsc, BlockchainEcosystem.avalanche, BlockchainEcosystem.tron],
    ),
    ChainCategory(
      label: 'Rust Chains',
      color: 0xFF9945FF,
      chains: [BlockchainEcosystem.solana, BlockchainEcosystem.near, BlockchainEcosystem.cosmos],
    ),
    ChainCategory(
      label: 'Move Chains',
      color: 0xFF2DD8A3,
      chains: [BlockchainEcosystem.aptos, BlockchainEcosystem.sui],
    ),
    ChainCategory(
      label: 'Other VMs',
      color: 0xFFFF4F00,
      chains: [BlockchainEcosystem.starknet, BlockchainEcosystem.algorand, BlockchainEcosystem.polkadot, BlockchainEcosystem.cardano, BlockchainEcosystem.ton],
    ),
  ];
}

// ── Detection Result ──
class ChainDetectionResult {
  final BlockchainEcosystem detectedChain;
  final String detectedLanguage;
  final int confidence;
  final String contractType;
  final List<String> features;
  final String complexity;

  ChainDetectionResult({
    required this.detectedChain,
    required this.detectedLanguage,
    required this.confidence,
    required this.contractType,
    required this.features,
    required this.complexity,
  });

  factory ChainDetectionResult.fromJson(Map<String, dynamic> json) {
    return ChainDetectionResult(
      detectedChain: _parseEcosystem(json['detectedChain'] as String? ?? 'ethereum'),
      detectedLanguage: json['detectedLanguage'] as String? ?? 'solidity',
      confidence: (json['confidence'] as num?)?.toInt() ?? 0,
      contractType: json['contractType'] as String? ?? 'unknown',
      features: (json['features'] as List<dynamic>?)?.map((e) => e.toString()).toList() ?? [],
      complexity: json['complexity'] as String? ?? 'moderate',
    );
  }
}

// ── Feature Mapping ──
class FeatureMapping {
  final String sourceFeature;
  final String? targetEquivalent;
  final String status; // direct, adapted, workaround, unsupported
  final String notes;

  FeatureMapping({
    required this.sourceFeature,
    this.targetEquivalent,
    required this.status,
    required this.notes,
  });

  factory FeatureMapping.fromJson(Map<String, dynamic> json) {
    return FeatureMapping(
      sourceFeature: json['sourceFeature'] as String? ?? '',
      targetEquivalent: json['targetEquivalent'] as String?,
      status: json['status'] as String? ?? 'adapted',
      notes: json['notes'] as String? ?? '',
    );
  }
}

// ── Breaking Change ──
class BreakingChange {
  final String feature;
  final String reason;
  final String severity; // critical, high, medium, low
  final String suggestedFix;

  BreakingChange({
    required this.feature,
    required this.reason,
    required this.severity,
    required this.suggestedFix,
  });

  factory BreakingChange.fromJson(Map<String, dynamic> json) {
    return BreakingChange(
      feature: json['feature'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      severity: json['severity'] as String? ?? 'medium',
      suggestedFix: json['suggestedFix'] as String? ?? '',
    );
  }
}

// ── Migration Warning ──
class MigrationWarning {
  final String category;
  final String message;
  final String severity;

  MigrationWarning({required this.category, required this.message, required this.severity});

  factory MigrationWarning.fromJson(Map<String, dynamic> json) {
    return MigrationWarning(
      category: json['category'] as String? ?? '',
      message: json['message'] as String? ?? '',
      severity: json['severity'] as String? ?? 'medium',
    );
  }
}

// ── Compatibility Report ──
class CompatibilityReport {
  final int overallScore;
  final String feasibility;
  final String estimatedEffort;
  final List<FeatureMapping> featureMapping;
  final List<BreakingChange> breakingChanges;
  final List<MigrationWarning> warnings;
  final List<String> recommendations;

  CompatibilityReport({
    required this.overallScore,
    required this.feasibility,
    required this.estimatedEffort,
    required this.featureMapping,
    required this.breakingChanges,
    required this.warnings,
    required this.recommendations,
  });

  factory CompatibilityReport.fromJson(Map<String, dynamic> json) {
    return CompatibilityReport(
      overallScore: (json['overallScore'] as num?)?.toInt() ?? 0,
      feasibility: json['feasibility'] as String? ?? 'moderate',
      estimatedEffort: json['estimatedEffort'] as String? ?? '',
      featureMapping: (json['featureMapping'] as List<dynamic>?)
              ?.map((e) => FeatureMapping.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      breakingChanges: (json['breakingChanges'] as List<dynamic>?)
              ?.map((e) => BreakingChange.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      warnings: (json['warnings'] as List<dynamic>?)
              ?.map((e) => MigrationWarning.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      recommendations: (json['recommendations'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ?? [],
    );
  }
}

// ── Migration Note ──
class MigrationNote {
  final String type; // info, warning, change, manual-review
  final String section;
  final String message;

  MigrationNote({required this.type, required this.section, required this.message});

  factory MigrationNote.fromJson(Map<String, dynamic> json) {
    return MigrationNote(
      type: json['type'] as String? ?? 'info',
      section: json['section'] as String? ?? '',
      message: json['message'] as String? ?? '',
    );
  }
}

// ── Migration Stats ──
class MigrationStats {
  final int sourceLinesOfCode;
  final int targetLinesOfCode;
  final int featuresPreserved;
  final int featuresAdapted;
  final int featuresUnsupported;
  final int migrationTime;
  final int aiIterations;
  final int confidenceScore;

  MigrationStats({
    required this.sourceLinesOfCode,
    required this.targetLinesOfCode,
    required this.featuresPreserved,
    required this.featuresAdapted,
    required this.featuresUnsupported,
    required this.migrationTime,
    required this.aiIterations,
    required this.confidenceScore,
  });

  factory MigrationStats.fromJson(Map<String, dynamic> json) {
    return MigrationStats(
      sourceLinesOfCode: (json['sourceLinesOfCode'] as num?)?.toInt() ?? 0,
      targetLinesOfCode: (json['targetLinesOfCode'] as num?)?.toInt() ?? 0,
      featuresPreserved: (json['featuresPreserved'] as num?)?.toInt() ?? 0,
      featuresAdapted: (json['featuresAdapted'] as num?)?.toInt() ?? 0,
      featuresUnsupported: (json['featuresUnsupported'] as num?)?.toInt() ?? 0,
      migrationTime: (json['migrationTime'] as num?)?.toInt() ?? 0,
      aiIterations: (json['aiIterations'] as num?)?.toInt() ?? 0,
      confidenceScore: (json['confidenceScore'] as num?)?.toInt() ?? 0,
    );
  }
}

// ── Migration Response ──
class MigrationResponse {
  final bool success;
  final String migrationId;
  final ChainDetectionResult sourceAnalysis;
  final CompatibilityReport compatibility;
  final String migratedCode;
  final String? testCode;
  final List<MigrationNote> migrationNotes;
  final MigrationStats stats;
  final String timestamp;

  MigrationResponse({
    required this.success,
    required this.migrationId,
    required this.sourceAnalysis,
    required this.compatibility,
    required this.migratedCode,
    this.testCode,
    required this.migrationNotes,
    required this.stats,
    required this.timestamp,
  });

  factory MigrationResponse.fromJson(Map<String, dynamic> json) {
    return MigrationResponse(
      success: json['success'] as bool? ?? false,
      migrationId: json['migrationId'] as String? ?? '',
      sourceAnalysis: ChainDetectionResult.fromJson(
        json['sourceAnalysis'] as Map<String, dynamic>? ?? {},
      ),
      compatibility: CompatibilityReport.fromJson(
        json['compatibility'] as Map<String, dynamic>? ?? {},
      ),
      migratedCode: json['migratedCode'] as String? ?? '',
      testCode: json['testCode'] as String?,
      migrationNotes: (json['migrationNotes'] as List<dynamic>?)
              ?.map((e) => MigrationNote.fromJson(e as Map<String, dynamic>))
              .toList() ?? [],
      stats: MigrationStats.fromJson(
        json['stats'] as Map<String, dynamic>? ?? {},
      ),
      timestamp: json['timestamp'] as String? ?? DateTime.now().toIso8601String(),
    );
  }
}

// ── Helper ──
BlockchainEcosystem _parseEcosystem(String value) {
  for (final e in BlockchainEcosystem.values) {
    if (e.name == value) return e;
  }
  return BlockchainEcosystem.ethereum;
}

// ═══════════════════════════════════════════════════════
// Deployment (Post-Migration)
// ═══════════════════════════════════════════════════════

class TestnetInfo {
  final String id;
  final String name;
  final String ecosystem;

  TestnetInfo({required this.id, required this.name, required this.ecosystem});

  factory TestnetInfo.fromJson(Map<String, dynamic> json) {
    return TestnetInfo(
      id: json['id'] as String? ?? '',
      name: json['name'] as String? ?? '',
      ecosystem: json['ecosystem'] as String? ?? '',
    );
  }
}

class MigrationDeploymentInfo {
  final bool canDeployDirectly;
  final String deploymentNetwork;
  final String reason;
  final List<String> instructions;
  final List<TestnetInfo> availableTestnets;
  final List<String> requiredTools;
  final String documentationUrl;

  MigrationDeploymentInfo({
    required this.canDeployDirectly,
    required this.deploymentNetwork,
    required this.reason,
    required this.instructions,
    required this.availableTestnets,
    required this.requiredTools,
    required this.documentationUrl,
  });

  factory MigrationDeploymentInfo.fromJson(Map<String, dynamic> json) {
    return MigrationDeploymentInfo(
      canDeployDirectly: json['canDeployDirectly'] as bool? ?? false,
      deploymentNetwork: json['deploymentNetwork'] as String? ?? '',
      reason: json['reason'] as String? ?? '',
      instructions: (json['instructions'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      availableTestnets: (json['availableTestnets'] as List<dynamic>?)
              ?.map((e) => TestnetInfo.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      requiredTools: (json['requiredTools'] as List<dynamic>?)
              ?.map((e) => e.toString())
              .toList() ??
          [],
      documentationUrl: json['documentationUrl'] as String? ?? '',
    );
  }
}

class MigrationDeployResponse {
  final bool success;
  final bool deployed;
  final String targetChain;
  final MigrationDeploymentInfo? deploymentInfo;
  final String? contractAddress;
  final String? transactionHash;
  final String? explorerUrl;
  final String? network;
  final bool? compilationRequired;
  final String? deploymentGuide;
  final String? error;

  MigrationDeployResponse({
    required this.success,
    required this.deployed,
    required this.targetChain,
    this.deploymentInfo,
    this.contractAddress,
    this.transactionHash,
    this.explorerUrl,
    this.network,
    this.compilationRequired,
    this.deploymentGuide,
    this.error,
  });

  factory MigrationDeployResponse.fromJson(Map<String, dynamic> json) {
    return MigrationDeployResponse(
      success: json['success'] as bool? ?? false,
      deployed: json['deployed'] as bool? ?? false,
      targetChain: json['targetChain'] as String? ?? '',
      deploymentInfo: json['deploymentInfo'] != null
          ? MigrationDeploymentInfo.fromJson(
              json['deploymentInfo'] as Map<String, dynamic>)
          : null,
      contractAddress: json['contractAddress'] as String?,
      transactionHash: json['transactionHash'] as String?,
      explorerUrl: json['explorerUrl'] as String?,
      network: json['network'] as String?,
      compilationRequired: json['compilationRequired'] as bool?,
      deploymentGuide: json['deploymentGuide'] as String?,
      error: json['error'] as String?,
    );
  }
}
