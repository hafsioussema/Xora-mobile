import 'dart:convert';
import 'package:http/http.dart' as http;
import '../models/template.model.dart';
import '../models/analysis_response_model.dart';

class TemplateRepository {
  static const String baseUrl = 'http://localhost:3001/api';

  final http.Client httpClient;

  TemplateRepository({http.Client? client}) : httpClient = client ?? http.Client();

  /// Get all available templates
  Future<List<SmartContractTemplate>> getTemplates() async {
    try {
      final response = await httpClient.get(
        Uri.parse('$baseUrl/templates'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        final List<dynamic> jsonList = jsonDecode(response.body);
        return jsonList
            .map((json) => SmartContractTemplate.fromJson(json as Map<String, dynamic>))
            .toList();
      } else {
        throw Exception('Failed to load templates: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching templates: $e');
    }
  }

  /// Get single template by ID
  Future<SmartContractTemplate> getTemplateById(String templateId) async {
    try {
      final response = await httpClient.get(
        Uri.parse('$baseUrl/templates/$templateId'),
        headers: {'Content-Type': 'application/json'},
      );

      if (response.statusCode == 200) {
        return SmartContractTemplate.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Failed to load template: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error fetching template: $e');
    }
  }

  /// Select best matching template based on analysis
  Future<TemplateSelectionResult> selectTemplate(AnalysisResponse analysis) async {
    try {
      final response = await httpClient.post(
        Uri.parse('$baseUrl/templates/select'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode(analysis.toJson()),
      );

      if (response.statusCode == 200) {
        return TemplateSelectionResult.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Failed to select template: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error selecting template: $e');
    }
  }

  /// Generate contract code from template and parameters
  Future<GeneratedContractCode> fillTemplate(
    String templateId,
    Map<String, dynamic> parameters,
  ) async {
    try {
      final response = await httpClient.post(
        Uri.parse('$baseUrl/templates/fill'),
        headers: {'Content-Type': 'application/json'},
        body: jsonEncode({
          'templateId': templateId,
          'parameters': parameters,
        }),
      );

      if (response.statusCode == 200) {
        return GeneratedContractCode.fromJson(
            jsonDecode(response.body) as Map<String, dynamic>);
      } else {
        throw Exception('Failed to generate code: ${response.statusCode}');
      }
    } catch (e) {
      throw Exception('Error generating code: $e');
    }
  }
}
