import 'analysis_response_model.dart';
import 'security_audit_model.dart';

/// Blueprint from AI code generation
class ContractBlueprint {
  final String contractName;
  final String description;
  final String solidityVersion;
  final String license;
  final List<String> inheritance;
  final List<dynamic> stateVariables;
  final List<dynamic> functions;
  final List<dynamic> events;
  final List<String> imports;

  ContractBlueprint({
    required this.contractName,
    required this.description,
    required this.solidityVersion,
    required this.license,
    required this.inheritance,
    required this.stateVariables,
    required this.functions,
    required this.events,
    required this.imports,
  });

  factory ContractBlueprint.fromJson(Map<String, dynamic> json) {
    return ContractBlueprint(
      contractName: json['contractName'] as String? ?? 'Unknown',
      description: json['description'] as String? ?? '',
      solidityVersion: json['solidityVersion'] as String? ?? '^0.8.20',
      license: json['license'] as String? ?? 'MIT',
      inheritance: List<String>.from(json['inheritance'] as List? ?? []),
      stateVariables: json['stateVariables'] as List? ?? [],
      functions: json['functions'] as List? ?? [],
      events: json['events'] as List? ?? [],
      imports: List<String>.from(json['imports'] as List? ?? []),
    );
  }
}

/// Compilation result
class CompilationResult {
  final bool success;
  final List<CompilationError> errors;
  final String? abi;
  final String? bytecode;

  CompilationResult({required this.success, required this.errors, this.abi, this.bytecode});

  factory CompilationResult.fromJson(Map<String, dynamic> json) {
    return CompilationResult(
      success: json['success'] as bool? ?? false,
      errors: (json['errors'] as List? ?? [])
          .map((e) => CompilationError.fromJson(e as Map<String, dynamic>))
          .toList(),
      abi: json['abi'] as String?,
      bytecode: json['bytecode'] as String?,
    );
  }
}

class CompilationError {
  final String message;
  final int? line;

  CompilationError({required this.message, this.line});

  factory CompilationError.fromJson(Map<String, dynamic> json) {
    return CompilationError(
      message: json['message'] as String? ?? '',
      line: json['line'] as int?,
    );
  }
}

/// Single iteration result
class IterationResult {
  final int iteration;
  final String code;
  final CompilationResult compilation;

  IterationResult({
    required this.iteration,
    required this.code,
    required this.compilation,
  });

  factory IterationResult.fromJson(Map<String, dynamic> json) {
    return IterationResult(
      iteration: json['iteration'] as int? ?? 0,
      code: json['code'] as String? ?? '',
      compilation: CompilationResult.fromJson(
        json['compilation'] as Map<String, dynamic>? ?? {},
      ),
    );
  }
}

/// Code generation sub-result
class CodeGenerationResult {
  final bool success;
  final ContractBlueprint blueprint;
  final String code;
  final CompilationResult compilation;
  final List<IterationResult> iterations;
  final int totalIterations;
  final int generationTime;

  CodeGenerationResult({
    required this.success,
    required this.blueprint,
    required this.code,
    required this.compilation,
    required this.iterations,
    required this.totalIterations,
    required this.generationTime,
  });

  factory CodeGenerationResult.fromJson(Map<String, dynamic> json) {
    return CodeGenerationResult(
      success: json['success'] as bool? ?? false,
      blueprint: ContractBlueprint.fromJson(
        json['blueprint'] as Map<String, dynamic>? ?? {},
      ),
      code: json['code'] as String? ?? '',
      compilation: CompilationResult.fromJson(
        json['compilation'] as Map<String, dynamic>? ?? {},
      ),
      iterations: (json['iterations'] as List? ?? [])
          .map((e) => IterationResult.fromJson(e as Map<String, dynamic>))
          .toList(),
      totalIterations: json['totalIterations'] as int? ?? 0,
      generationTime: json['generationTime'] as int? ?? 0,
    );
  }
}

/// Full API response from /api/integration/analyze-and-generate
class CodeGenerationResponse {
  final AnalysisResponse analysis;
  final CodeGenerationResult codeGeneration;
  final bool success;
  final int totalTime;
  final String message;
  final SecurityAuditResult? securityAudit;

  CodeGenerationResponse({
    required this.analysis,
    required this.codeGeneration,
    required this.success,
    required this.totalTime,
    required this.message,
    this.securityAudit,
  });

  factory CodeGenerationResponse.fromJson(Map<String, dynamic> json) {
    return CodeGenerationResponse(
      analysis: AnalysisResponse.fromJson(
        json['analysis'] as Map<String, dynamic>? ?? {},
      ),
      codeGeneration: CodeGenerationResult.fromJson(
        json['codeGeneration'] as Map<String, dynamic>? ?? {},
      ),
      success: json['success'] as bool? ?? false,
      totalTime: json['totalTime'] as int? ?? 0,
      message: json['message'] as String? ?? '',
      securityAudit: json['securityAudit'] != null
          ? SecurityAuditResult.fromJson(json['securityAudit'] as Map<String, dynamic>)
          : null,
    );
  }
}
