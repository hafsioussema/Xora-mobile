import 'package:json_annotation/json_annotation.dart';

part 'analysis_response_model.g.dart';

@JsonSerializable()
class AnalysisResponse {
  final String detectedType;
  final int confidenceScore;
  final String summary;
  @JsonKey(defaultValue: [])
  final List<String> features;
  final Map<String, dynamic> parameters;
  @JsonKey(defaultValue: [])
  final List<String> risks;
  @JsonKey(defaultValue: [])
  final List<String> suggestions;
  @JsonKey(defaultValue: [])
  final List<String> advice;
  final bool isValid;
  final String? clarification;

  AnalysisResponse({
    required this.detectedType,
    required this.confidenceScore,
    required this.summary,
    this.features = const [],
    this.parameters = const {},
    this.risks = const [],
    this.suggestions = const [],
    this.advice = const [],
    this.isValid = true,
    this.clarification,
  });

  factory AnalysisResponse.fromJson(Map<String, dynamic> json) =>
      _$AnalysisResponseFromJson(json);

  Map<String, dynamic> toJson() => _$AnalysisResponseToJson(this);
}
