import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../../../../services/api_service.dart';
import '../models/workflow_model.dart';
import '../models/template_model.dart';

class WorkflowRepository {
  final ApiService _apiService;
  final Logger _logger = Logger();

  WorkflowRepository({ApiService? apiService})
      : _apiService = apiService ?? ApiService();

  /// Récupérer la liste des workflows
  Future<List<WorkflowModel>> getWorkflows() async {
    try {
      final response = await _apiService.get('/workflows');
      return (response.data as List)
          .map((e) => WorkflowModel.fromJson(e))
          .toList();
    } catch (e) {
      _logger.e('Error fetching workflows: $e');
      rethrow;
    }
  }

  /// Récupérer les statistiques d'un workflow
  Future<WorkflowStatsModel> getWorkflowStats(String id, {String range = '24h'}) async {
    try {
      final response = await _apiService.get(
        '/workflows/$id/stats',
        queryParameters: {'range': range},
      );
      return WorkflowStatsModel.fromJson(response.data);
    } catch (e) {
      _logger.e('Error fetching workflow stats: $e');
      rethrow;
    }
  }

  /// Récupérer l'historique d'exécution d'un workflow
  Future<List<ExecutionHistoryModel>> getExecutions(String id, {int limit = 20}) async {
    try {
      final response = await _apiService.get(
        '/workflows/$id/executions',
        queryParameters: {'limit': limit.toString()},
      );
      // Backend returns: { executions: [...], stats: {...} }
      // OR directly an array — handle both
      if (response.data is Map) {
        final list = response.data['executions'] as List<dynamic>? ?? [];
        return list.map((e) => ExecutionHistoryModel.fromJson(e)).toList();
      } else if (response.data is List) {
        return (response.data as List)
            .map((e) => ExecutionHistoryModel.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      _logger.e('Error fetching executions: $e');
      rethrow;
    }
  }

  /// Récupérer les stats agrégées (active bots, total runs, uptime)
  Future<Map<String, dynamic>> getSummaryStats() async {
    try {
      final response = await _apiService.get('/workflows/summary-stats');
      return Map<String, dynamic>.from(response.data);
    } catch (e) {
      _logger.e('Error fetching summary stats: $e');
      rethrow;
    }
  }

  /// Activer/Désactiver un workflow
  Future<void> toggleWorkflow(String id, bool activate) async {
    try {
      final endpoint = activate ? 'activate' : 'deactivate';
      await _apiService.patch('/workflows/$id/$endpoint', data: {});
    } catch (e) {
      _logger.e('Error toggling workflow: $e');
      rethrow;
    }
  }

  /// Supprimer un workflow
  Future<void> deleteWorkflow(String id) async {
    try {
      await _apiService.delete('/workflows/$id');
    } catch (e) {
      _logger.e('Error deleting workflow: $e');
      rethrow;
    }
  }

  /// Récupérer les templates disponibles
  Future<List<TemplateModel>> getTemplates() async {
    try {
      final response = await _apiService.get('/workflows/templates');
      // The API returns { templates: { telegram: [], whatsapp: [] } }
      // We'll focus on telegram for now as per requirements
      final data = response.data;
      if (data['templates'] != null && data['templates']['telegram'] != null) {
        return (data['templates']['telegram'] as List)
            .map((e) => TemplateModel.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      _logger.e('Error fetching templates: $e');
      return [];
    }
  }

  /// Créer un nouveau workflow
  Future<WorkflowModel> createWorkflow(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/workflows', data: data);
      return WorkflowModel.fromJson(response.data);
    } catch (e) {
      _logger.e('Error creating workflow: $e');
      rethrow;
    }
  }
}
