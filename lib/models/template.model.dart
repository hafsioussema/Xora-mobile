/// Feature extension for advanced template customization (matches web FeatureExtension)
class FeatureExtension {
  final String id;
  final String name;
  final String description;
  final String category; // security, access, utility, compliance, gas, upgrade
  final List<String> incompatibleWith;
  final List<String> requires;
  final List<String> imports;
  final List<String> inheritances;
  final String? constructorCode;
  final String bodyCode;
  final List<String> overrides;
  final List<TemplateParameter> parameters;
  final String gasImpact; // none, low, medium, high
  final String? securityNotes;

  FeatureExtension({
    required this.id,
    required this.name,
    required this.description,
    required this.category,
    this.incompatibleWith = const [],
    this.requires = const [],
    this.imports = const [],
    this.inheritances = const [],
    this.constructorCode,
    required this.bodyCode,
    this.overrides = const [],
    this.parameters = const [],
    required this.gasImpact,
    this.securityNotes,
  });

  factory FeatureExtension.fromJson(Map<String, dynamic> json) {
    return FeatureExtension(
      id: json['id'] as String,
      name: json['name'] as String,
      description: json['description'] as String,
      category: json['category'] as String,
      incompatibleWith: List<String>.from(json['incompatibleWith'] as List? ?? []),
      requires: List<String>.from(json['requires'] as List? ?? []),
      imports: List<String>.from(json['imports'] as List? ?? []),
      inheritances: List<String>.from(json['inheritances'] as List? ?? []),
      constructorCode: json['constructorCode'] as String?,
      bodyCode: json['bodyCode'] as String? ?? '',
      overrides: List<String>.from(json['overrides'] as List? ?? []),
      parameters: (json['parameters'] as List? ?? [])
          .map((p) => TemplateParameter.fromJson(p as Map<String, dynamic>))
          .toList(),
      gasImpact: json['gasImpact'] as String? ?? 'none',
      securityNotes: json['securityNotes'] as String?,
    );
  }
}

/// Advanced fill options (matches web AdvancedFillOptions)
class AdvancedFillOptions {
  String license;
  String solcVersion;
  int optimizerRuns;
  bool natspec;

  AdvancedFillOptions({
    this.license = 'MIT',
    this.solcVersion = '^0.8.20',
    this.optimizerRuns = 200,
    this.natspec = true,
  });

  Map<String, dynamic> toJson() => {
    'license': license,
    'solcVersion': solcVersion,
    'optimizerRuns': optimizerRuns,
    'natspec': natspec,
  };
}

class SmartContractTemplate {
  final String id;
  final String name;
  final String category;
  final String version;
  final String description;
  final List<String> tags;
  final String baseCode;
  final List<String> imports;
  final List<TemplateParameter> parameters;
  final List<FeatureExtension> features;
  final String complexity;
  final String estimatedGasUsage;
  final String auditStatus;
  final List<String> matchKeywords;
  final List<String> relatedFeatures;

  SmartContractTemplate({
    required this.id,
    required this.name,
    required this.category,
    required this.version,
    required this.description,
    required this.tags,
    required this.baseCode,
    required this.imports,
    required this.parameters,
    this.features = const [],
    required this.complexity,
    required this.estimatedGasUsage,
    required this.auditStatus,
    required this.matchKeywords,
    required this.relatedFeatures,
  });

  factory SmartContractTemplate.fromJson(Map<String, dynamic> json) {
    return SmartContractTemplate(
      id: json['id'] as String,
      name: json['name'] as String,
      category: json['category'] as String,
      version: json['version'] as String,
      description: json['description'] as String,
      tags: List<String>.from(json['tags'] as List? ?? []),
      baseCode: json['baseCode'] as String? ?? '',
      imports: List<String>.from(json['imports'] as List? ?? []),
      parameters: (json['parameters'] as List? ?? [])
          .map((p) => TemplateParameter.fromJson(p as Map<String, dynamic>))
          .toList(),
      features: (json['features'] as List? ?? [])
          .map((f) => FeatureExtension.fromJson(f as Map<String, dynamic>))
          .toList(),
      complexity: json['complexity'] as String? ?? 'beginner',
      estimatedGasUsage: json['estimatedGasUsage'] as String? ?? 'N/A',
      auditStatus: json['auditStatus'] as String? ?? 'none',
      matchKeywords: List<String>.from(json['matchKeywords'] as List? ?? []),
      relatedFeatures: List<String>.from(json['relatedFeatures'] as List? ?? []),
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'id': id,
      'name': name,
      'category': category,
      'version': version,
      'description': description,
      'tags': tags,
      'baseCode': baseCode,
      'imports': imports,
      'parameters': parameters.map((p) => p.toJson()).toList(),
      'complexity': complexity,
      'estimatedGasUsage': estimatedGasUsage,
      'auditStatus': auditStatus,
      'matchKeywords': matchKeywords,
      'relatedFeatures': relatedFeatures,
    };
  }
}

class TemplateParameter {
  final String key;
  final String label;
  final String type; // string, number, boolean, enum
  final String description;
  final bool required;
  final String? pattern;
  final dynamic min;
  final dynamic max;
  final List<String>? enumValues;
  final dynamic defaultValue;

  TemplateParameter({
    required this.key,
    required this.label,
    required this.type,
    required this.description,
    required this.required,
    this.pattern,
    this.min,
    this.max,
    this.enumValues,
    this.defaultValue,
  });

  factory TemplateParameter.fromJson(Map<String, dynamic> json) {
    return TemplateParameter(
      key: json['key'] as String,
      label: json['label'] as String,
      type: json['type'] as String,
      description: json['description'] as String,
      required: json['required'] as bool? ?? false,
      pattern: json['pattern'] as String?,
      min: json['min'],
      max: json['max'],
      enumValues: json['enum'] != null
          ? List<String>.from(json['enum'] as List)
          : null,
      defaultValue: json['defaultValue'],
    );
  }

  Map<String, dynamic> toJson() {
    return {
      'key': key,
      'label': label,
      'type': type,
      'description': description,
      'required': required,
      'pattern': pattern,
      'min': min,
      'max': max,
      'enum': enumValues,
      'defaultValue': defaultValue,
    };
  }
}

class TemplateSelectionResult {
  final String templateId;
  final int matchScore;
  final List<String> matchedKeywords;
  final List<String> foundParameters;

  TemplateSelectionResult({
    required this.templateId,
    required this.matchScore,
    required this.matchedKeywords,
    required this.foundParameters,
  });

  factory TemplateSelectionResult.fromJson(Map<String, dynamic> json) {
    return TemplateSelectionResult(
      templateId: json['templateId'] as String,
      matchScore: json['matchScore'] as int,
      matchedKeywords: List<String>.from(json['matchedKeywords'] as List? ?? []),
      foundParameters: List<String>.from(json['foundParameters'] as List? ?? []),
    );
  }
}

class GeneratedContractCode {
  final String filledCode;
  final Map<String, dynamic> metadata;

  GeneratedContractCode({
    required this.filledCode,
    required this.metadata,
  });

  factory GeneratedContractCode.fromJson(Map<String, dynamic> json) {
    return GeneratedContractCode(
      filledCode: json['filledCode'] as String,
      metadata: json['metadata'] as Map<String, dynamic>? ?? {},
    );
  }
}


