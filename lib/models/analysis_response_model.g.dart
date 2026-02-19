// GENERATED CODE - DO NOT MODIFY BY HAND

part of 'analysis_response_model.dart';

// **************************************************************************
// JsonSerializableGenerator
// **************************************************************************

AnalysisResponse _$AnalysisResponseFromJson(Map<String, dynamic> json) =>
    AnalysisResponse(
      detectedType: json['detectedType'] as String,
      confidenceScore: (json['confidenceScore'] as num).toInt(),
      summary: json['summary'] as String,
      features: (json['features'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      parameters: json['parameters'] as Map<String, dynamic>? ?? const {},
      risks:
          (json['risks'] as List<dynamic>?)?.map((e) => e as String).toList() ??
              [],
      suggestions: (json['suggestions'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      advice: (json['advice'] as List<dynamic>?)
              ?.map((e) => e as String)
              .toList() ??
          [],
      isValid: json['isValid'] as bool? ?? true,
      clarification: json['clarification'] as String?,
    );

Map<String, dynamic> _$AnalysisResponseToJson(AnalysisResponse instance) =>
    <String, dynamic>{
      'detectedType': instance.detectedType,
      'confidenceScore': instance.confidenceScore,
      'summary': instance.summary,
      'features': instance.features,
      'parameters': instance.parameters,
      'risks': instance.risks,
      'suggestions': instance.suggestions,
      'advice': instance.advice,
      'isValid': instance.isValid,
      'clarification': instance.clarification,
    };
