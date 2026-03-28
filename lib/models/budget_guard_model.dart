/// Smart Budget Guard — Dart Models (mirrors types/budget-guard.ts)

enum ComplexityLevel { simple, medium, complex }

enum ExecutionMode { safe, unlimited }

enum BudgetRiskLevel { low, medium, high }

enum CostStepStatus { pending, running, completed, skipped }

enum CostTrackerStatus { running, completed, stopped, overBudget }

// ──────────────────────────────────────────────
// Feature Score
// ──────────────────────────────────────────────
class FeatureScore {
  final String feature;
  final String label;
  final double score;
  final bool detected;

  FeatureScore({
    required this.feature,
    required this.label,
    required this.score,
    required this.detected,
  });

  factory FeatureScore.fromJson(Map<String, dynamic> json) => FeatureScore(
        feature: json['feature'] as String? ?? '',
        label: json['label'] as String? ?? '',
        score: (json['score'] as num?)?.toDouble() ?? 0,
        detected: json['detected'] as bool? ?? false,
      );
}

// ──────────────────────────────────────────────
// Cost Estimation
// ──────────────────────────────────────────────
class CostEstimation {
  final int estimatedMin;
  final int estimatedMax;
  final ComplexityLevel complexity;
  final List<FeatureScore> featureScores;
  final double totalFeatureScore;
  final double confidencePercent;
  final int suggestedBudget;
  final String estimatedAt;

  CostEstimation({
    required this.estimatedMin,
    required this.estimatedMax,
    required this.complexity,
    required this.featureScores,
    required this.totalFeatureScore,
    required this.confidencePercent,
    required this.suggestedBudget,
    required this.estimatedAt,
  });

  factory CostEstimation.fromJson(Map<String, dynamic> json) {
    return CostEstimation(
      estimatedMin: (json['estimatedMin'] as num?)?.toInt() ?? 0,
      estimatedMax: (json['estimatedMax'] as num?)?.toInt() ?? 0,
      complexity: _parseComplexity(json['complexity']),
      featureScores: (json['featureScores'] as List<dynamic>?)
              ?.map((e) => FeatureScore.fromJson(e as Map<String, dynamic>))
              .toList() ??
          [],
      totalFeatureScore:
          (json['totalFeatureScore'] as num?)?.toDouble() ?? 0,
      confidencePercent:
          (json['confidencePercent'] as num?)?.toDouble() ?? 0,
      suggestedBudget: (json['suggestedBudget'] as num?)?.toInt() ?? 0,
      estimatedAt: json['estimatedAt'] as String? ?? '',
    );
  }
}

// ──────────────────────────────────────────────
// Budget Interval
// ──────────────────────────────────────────────
class BudgetInterval {
  final int allowedMin;
  final int allowedMax;

  BudgetInterval({required this.allowedMin, required this.allowedMax});

  factory BudgetInterval.fromJson(Map<String, dynamic> json) =>
      BudgetInterval(
        allowedMin: (json['allowedMin'] as num?)?.toInt() ?? 0,
        allowedMax: (json['allowedMax'] as num?)?.toInt() ?? 0,
      );
}

// ──────────────────────────────────────────────
// Budget Config
// ──────────────────────────────────────────────
class BudgetConfig {
  final int maxBudget;
  final ExecutionMode executionMode;
  final BudgetInterval interval;
  final BudgetRiskLevel riskLevel;
  final double estimatedSuccessRate;

  BudgetConfig({
    required this.maxBudget,
    required this.executionMode,
    required this.interval,
    required this.riskLevel,
    required this.estimatedSuccessRate,
  });

  factory BudgetConfig.fromJson(Map<String, dynamic> json) => BudgetConfig(
        maxBudget: (json['maxBudget'] as num?)?.toInt() ?? 0,
        executionMode: _parseExecutionMode(json['executionMode']),
        interval:
            BudgetInterval.fromJson(json['interval'] as Map<String, dynamic>? ?? {}),
        riskLevel: _parseRiskLevel(json['riskLevel']),
        estimatedSuccessRate:
            (json['estimatedSuccessRate'] as num?)?.toDouble() ?? 0,
      );
}

// ──────────────────────────────────────────────
// Budget Validation
// ──────────────────────────────────────────────
class BudgetValidation {
  final bool valid;
  final BudgetRiskLevel riskLevel;
  final double estimatedSuccessRate;
  final BudgetInterval interval;
  final List<String> warnings;
  final String? suggestion;

  BudgetValidation({
    required this.valid,
    required this.riskLevel,
    required this.estimatedSuccessRate,
    required this.interval,
    required this.warnings,
    this.suggestion,
  });

  factory BudgetValidation.fromJson(Map<String, dynamic> json) =>
      BudgetValidation(
        valid: json['valid'] as bool? ?? false,
        riskLevel: _parseRiskLevel(json['riskLevel']),
        estimatedSuccessRate:
            (json['estimatedSuccessRate'] as num?)?.toDouble() ?? 0,
        interval:
            BudgetInterval.fromJson(json['interval'] as Map<String, dynamic>? ?? {}),
        warnings: (json['warnings'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        suggestion: json['suggestion'] as String?,
      );
}

// ──────────────────────────────────────────────
// Cost Step
// ──────────────────────────────────────────────
class CostStep {
  final String name;
  final int coinCost;
  final String startedAt;
  final String? completedAt;
  final CostStepStatus status;

  CostStep({
    required this.name,
    required this.coinCost,
    required this.startedAt,
    this.completedAt,
    required this.status,
  });

  factory CostStep.fromJson(Map<String, dynamic> json) => CostStep(
        name: json['name'] as String? ?? '',
        coinCost: (json['coinCost'] as num?)?.toInt() ?? 0,
        startedAt: json['startedAt'] as String? ?? '',
        completedAt: json['completedAt'] as String?,
        status: _parseCostStepStatus(json['status']),
      );
}

// ──────────────────────────────────────────────
// Cost Tracker
// ──────────────────────────────────────────────
class CostTracker {
  final String sessionId;
  final int totalBudget;
  final int coinsUsed;
  final int coinsRemaining;
  final double percentComplete;
  final double percentBudgetUsed;
  final String currentStep;
  final List<CostStep> steps;
  final String startedAt;
  final CostTrackerStatus status;

  CostTracker({
    required this.sessionId,
    required this.totalBudget,
    required this.coinsUsed,
    required this.coinsRemaining,
    required this.percentComplete,
    required this.percentBudgetUsed,
    required this.currentStep,
    required this.steps,
    required this.startedAt,
    required this.status,
  });

  factory CostTracker.fromJson(Map<String, dynamic> json) => CostTracker(
        sessionId: json['sessionId'] as String? ?? '',
        totalBudget: (json['totalBudget'] as num?)?.toInt() ?? 0,
        coinsUsed: (json['coinsUsed'] as num?)?.toInt() ?? 0,
        coinsRemaining: (json['coinsRemaining'] as num?)?.toInt() ?? 0,
        percentComplete:
            (json['percentComplete'] as num?)?.toDouble() ?? 0,
        percentBudgetUsed:
            (json['percentBudgetUsed'] as num?)?.toDouble() ?? 0,
        currentStep: json['currentStep'] as String? ?? '',
        steps: (json['steps'] as List<dynamic>?)
                ?.map((e) => CostStep.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        startedAt: json['startedAt'] as String? ?? '',
        status: _parseCostTrackerStatus(json['status']),
      );
}

// ──────────────────────────────────────────────
// Adaptive Suggestion
// ──────────────────────────────────────────────
class AdaptiveSuggestion {
  final ComplexityLevel originalComplexity;
  final ComplexityLevel suggestedComplexity;
  final List<String> removedFeatures;
  final List<String> keptFeatures;
  final CostEstimation newEstimatedCost;
  final String simplifiedPrompt;

  AdaptiveSuggestion({
    required this.originalComplexity,
    required this.suggestedComplexity,
    required this.removedFeatures,
    required this.keptFeatures,
    required this.newEstimatedCost,
    required this.simplifiedPrompt,
  });

  factory AdaptiveSuggestion.fromJson(Map<String, dynamic> json) =>
      AdaptiveSuggestion(
        originalComplexity: _parseComplexity(json['originalComplexity']),
        suggestedComplexity: _parseComplexity(json['suggestedComplexity']),
        removedFeatures: (json['removedFeatures'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        keptFeatures: (json['keptFeatures'] as List<dynamic>?)
                ?.map((e) => e.toString())
                .toList() ??
            [],
        newEstimatedCost: CostEstimation.fromJson(
            json['newEstimatedCost'] as Map<String, dynamic>? ?? {}),
        simplifiedPrompt: json['simplifiedPrompt'] as String? ?? '',
      );
}

// ──────────────────────────────────────────────
// Budget Guard Generation
// ──────────────────────────────────────────────
class CompilationError {
  final String message;
  final int line;

  CompilationError({required this.message, required this.line});

  factory CompilationError.fromJson(Map<String, dynamic> json) =>
      CompilationError(
        message: json['message'] as String? ?? '',
        line: (json['line'] as num?)?.toInt() ?? 0,
      );
}

class CompilationResult {
  final bool success;
  final List<CompilationError> errors;
  final String? abi;
  final String? bytecode;

  CompilationResult({
    required this.success,
    required this.errors,
    this.abi,
    this.bytecode,
  });

  factory CompilationResult.fromJson(Map<String, dynamic> json) =>
      CompilationResult(
        success: json['success'] as bool? ?? false,
        errors: (json['errors'] as List<dynamic>?)
                ?.map(
                    (e) => CompilationError.fromJson(e as Map<String, dynamic>))
                .toList() ??
            [],
        abi: json['abi'] as String?,
        bytecode: json['bytecode'] as String?,
      );
}

class BudgetGuardGeneration {
  final String code;
  final String contractName;
  final CompilationResult compilation;
  final int iterations;
  final double generationTime;

  BudgetGuardGeneration({
    required this.code,
    required this.contractName,
    required this.compilation,
    required this.iterations,
    required this.generationTime,
  });

  factory BudgetGuardGeneration.fromJson(Map<String, dynamic> json) =>
      BudgetGuardGeneration(
        code: json['code'] as String? ?? '',
        contractName: json['contractName'] as String? ?? '',
        compilation: CompilationResult.fromJson(
            json['compilation'] as Map<String, dynamic>? ?? {}),
        iterations: (json['iterations'] as num?)?.toInt() ?? 0,
        generationTime:
            (json['generationTime'] as num?)?.toDouble() ?? 0,
      );
}

// ──────────────────────────────────────────────
// Budget Guard Response (main response)
// ──────────────────────────────────────────────
class BudgetGuardResponse {
  final bool success;
  final CostEstimation estimation;
  final BudgetConfig budgetConfig;
  final CostTracker tracker;
  final BudgetGuardGeneration? generation;
  final AdaptiveSuggestion? adaptiveSuggestion;
  final String message;
  final int totalCoinsUsed;

  BudgetGuardResponse({
    required this.success,
    required this.estimation,
    required this.budgetConfig,
    required this.tracker,
    this.generation,
    this.adaptiveSuggestion,
    required this.message,
    required this.totalCoinsUsed,
  });

  factory BudgetGuardResponse.fromJson(Map<String, dynamic> json) =>
      BudgetGuardResponse(
        success: json['success'] as bool? ?? false,
        estimation: CostEstimation.fromJson(
            json['estimation'] as Map<String, dynamic>? ?? {}),
        budgetConfig: BudgetConfig.fromJson(
            json['budgetConfig'] as Map<String, dynamic>? ?? {}),
        tracker: CostTracker.fromJson(
            json['tracker'] as Map<String, dynamic>? ?? {}),
        generation: json['generation'] != null
            ? BudgetGuardGeneration.fromJson(
                json['generation'] as Map<String, dynamic>)
            : null,
        adaptiveSuggestion: json['adaptiveSuggestion'] != null
            ? AdaptiveSuggestion.fromJson(
                json['adaptiveSuggestion'] as Map<String, dynamic>)
            : null,
        message: json['message'] as String? ?? '',
        totalCoinsUsed: (json['totalCoinsUsed'] as num?)?.toInt() ?? 0,
      );
}

// ──────────────────────────────────────────────
// Budget Stream Event (SSE)
// ──────────────────────────────────────────────
enum BudgetStreamEventType {
  estimation,
  budgetCheck,
  generationProgress,
  costUpdate,
  adaptiveSuggestion,
  complete,
  error,
  budgetWarning,
}

class BudgetStreamEvent {
  final BudgetStreamEventType type;
  final String message;
  final BudgetGuardResponse? data;
  final CostTracker? tracker;
  final int timestamp;

  BudgetStreamEvent({
    required this.type,
    required this.message,
    this.data,
    this.tracker,
    required this.timestamp,
  });

  factory BudgetStreamEvent.fromJson(Map<String, dynamic> json) =>
      BudgetStreamEvent(
        type: _parseStreamEventType(json['type']),
        message: json['message'] as String? ?? '',
        data: json['data'] != null
            ? BudgetGuardResponse.fromJson(
                json['data'] as Map<String, dynamic>)
            : null,
        tracker: json['tracker'] != null
            ? CostTracker.fromJson(json['tracker'] as Map<String, dynamic>)
            : null,
        timestamp: (json['timestamp'] as num?)?.toInt() ?? 0,
      );
}

// ──────────────────────────────────────────────
// Helpers
// ──────────────────────────────────────────────
ComplexityLevel _parseComplexity(dynamic v) {
  switch (v?.toString()) {
    case 'simple':
      return ComplexityLevel.simple;
    case 'complex':
      return ComplexityLevel.complex;
    default:
      return ComplexityLevel.medium;
  }
}

ExecutionMode _parseExecutionMode(dynamic v) {
  return v?.toString() == 'unlimited'
      ? ExecutionMode.unlimited
      : ExecutionMode.safe;
}

BudgetRiskLevel _parseRiskLevel(dynamic v) {
  switch (v?.toString()) {
    case 'low':
      return BudgetRiskLevel.low;
    case 'high':
      return BudgetRiskLevel.high;
    default:
      return BudgetRiskLevel.medium;
  }
}

CostStepStatus _parseCostStepStatus(dynamic v) {
  switch (v?.toString()) {
    case 'running':
      return CostStepStatus.running;
    case 'completed':
      return CostStepStatus.completed;
    case 'skipped':
      return CostStepStatus.skipped;
    default:
      return CostStepStatus.pending;
  }
}

CostTrackerStatus _parseCostTrackerStatus(dynamic v) {
  switch (v?.toString()) {
    case 'completed':
      return CostTrackerStatus.completed;
    case 'stopped':
      return CostTrackerStatus.stopped;
    case 'over-budget':
      return CostTrackerStatus.overBudget;
    default:
      return CostTrackerStatus.running;
  }
}

BudgetStreamEventType _parseStreamEventType(dynamic v) {
  switch (v?.toString()) {
    case 'estimation':
      return BudgetStreamEventType.estimation;
    case 'budget-check':
      return BudgetStreamEventType.budgetCheck;
    case 'generation-progress':
      return BudgetStreamEventType.generationProgress;
    case 'cost-update':
      return BudgetStreamEventType.costUpdate;
    case 'adaptive-suggestion':
      return BudgetStreamEventType.adaptiveSuggestion;
    case 'complete':
      return BudgetStreamEventType.complete;
    case 'error':
      return BudgetStreamEventType.error;
    case 'budget-warning':
      return BudgetStreamEventType.budgetWarning;
    default:
      return BudgetStreamEventType.error;
  }
}
