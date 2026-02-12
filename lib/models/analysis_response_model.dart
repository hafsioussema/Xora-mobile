import 'package:json_annotation/json_annotation.dart';

part 'analysis_response_model.g.dart';

@JsonSerializable()
class AnalysisResponse {
  final String detectedType;
  final int confidenceScore;
  final String summary;
  final List<String> features;
  final Map<String, dynamic> parameters;
  final List<String> risks;

  AnalysisResponse({
    required this.detectedType,
    required this.confidenceScore,
    required this.summary,
    required this.features,
    required this.parameters,
    required this.risks,
  });

  factory AnalysisResponse.fromJson(Map<String, dynamic> json) =>
      _$AnalysisResponseFromJson(json);

  Map<String, dynamic> toJson() => _$AnalysisResponseToJson(this);
}
