import 'dart:io';
import 'package:dio/dio.dart';
import 'package:logger/logger.dart';
import '../../../../services/api_service.dart';
import '../models/workflow_model.dart';
import '../models/template_model.dart';
import '../models/knowledge_base_model.dart';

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

  /// Récupérer un workflow par ID
  Future<WorkflowModel> getWorkflowById(String workflowId) async {
    try {
      final response = await _apiService.get('/workflows/$workflowId');
      return WorkflowModel.fromJson(response.data as Map<String, dynamic>);
    } catch (e) {
      _logger.e('Error fetching workflow by id: $e');
      rethrow;
    }
  }

  /// Récupérer les statistiques d'un workflow
  Future<WorkflowStatsModel> getWorkflowStats(String id,
      {String range = '24h'}) async {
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
  Future<List<ExecutionHistoryModel>> getExecutions(String id,
      {int limit = 20}) async {
    try {
      final response = await _apiService.get(
        '/workflows/$id/executions',
        queryParameters: {'limit': limit.toString()},
      );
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

  /// Récupérer les stats agrégées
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
  Future<List<TemplateModel>> getTemplates(
      {String platform = 'telegram'}) async {
    try {
      final response = await _apiService.get('/workflows/templates');
      final data = response.data;
      if (data['templates'] != null && data['templates'][platform] != null) {
        return (data['templates'][platform] as List)
            .map((e) => TemplateModel.fromJson(e))
            .toList();
      }
      return [];
    } catch (e) {
      _logger.e('Error fetching templates: $e');
      return [];
    }
  }

  /// Récupérer les templates pour un mode manuel
  List<TemplateModel> getManualTemplates() {
    return [
      TemplateModel(
        id: 'manual',
        name: 'Manual Workflow',
        description: 'Create an empty workflow and configure it later.',
        icon: '🧱',
      ),
    ];
  }

  /// Créer un nouveau workflow
  Future<WorkflowModel> createWorkflow(Map<String, dynamic> data) async {
    try {
      final response = await _apiService.post('/workflows', data: data);
      final payload = response.data;
      if (payload is Map<String, dynamic>) {
        if (payload['workflow'] is Map<String, dynamic>) {
          return WorkflowModel.fromJson(
              payload['workflow'] as Map<String, dynamic>);
        }
        return WorkflowModel.fromJson(payload);
      }
      throw Exception('Invalid workflow payload returned by server');
    } catch (e) {
      _logger.e('Error creating workflow: $e');
      rethrow;
    }
  }

  // ========== GOOGLE OAUTH ==========

  Future<String> getGoogleAuthorizeUrl() async {
    try {
      final response = await _apiService.get('/google-auth/authorize');
      final data = response.data as Map<String, dynamic>;
      return (data['authUrl'] ?? '').toString();
    } catch (e) {
      _logger.e('Error getting Google authorize URL: $e');
      rethrow;
    }
  }

  Future<bool> getGoogleConnectionStatus() async {
    try {
      final response = await _apiService.get('/google-auth/status');
      final data = response.data as Map<String, dynamic>;
      return data['connected'] == true;
    } catch (e) {
      _logger.e('Error checking Google connection status: $e');
      return false;
    }
  }

  Future<void> disconnectGoogle() async {
    try {
      await _apiService.post('/google-auth/disconnect', data: {});
    } catch (e) {
      _logger.e('Error disconnecting Google account: $e');
      rethrow;
    }
  }

  // ========== AI CREATION ==========

  Future<Map<String, dynamic>> estimatePricing({
    required String feature,
    required String signal,
  }) async {
    try {
      final response = await _apiService.post(
        '/ai/pricing/estimate',
        data: {
          'feature': feature,
          'signal': signal,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error estimating workflow pricing: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> aiGenerateWorkflow({
    required String prompt,
    String? platform,
    List<String>? integrations,
    String? category,
    int? topK,
    String? billingMode,
    String? provider,
    String? model,
    String? apiKey,
  }) async {
    try {
      final response = await _apiService.post(
        '/ai/generate',
        data: {
          'prompt': prompt,
          if (platform != null) 'platform': platform,
          if (integrations != null && integrations.isNotEmpty)
            'integrations': integrations,
          if (category != null && category.isNotEmpty) 'category': category,
          if (topK != null) 'topK': topK,
          if (billingMode != null) 'billingMode': billingMode,
          if (provider != null && provider.isNotEmpty) 'provider': provider,
          if (model != null && model.isNotEmpty) 'model': model,
          if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error generating AI workflow: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> fetchAiProviderModels({
    required String provider,
    String? apiKey,
  }) async {
    try {
      final response = await _apiService.post(
        '/ai/providers/models',
        data: {
          'provider': provider,
          if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error fetching AI provider models: $e');
      rethrow;
    }
  }

  Future<String> getGithubAuthorizeUrl({String? returnTo}) async {
    try {
      final response = await _apiService.get(
        '/github-auth/authorize',
        queryParameters: {
          if (returnTo != null && returnTo.isNotEmpty) 'returnTo': returnTo,
        },
      );
      final data = response.data as Map<String, dynamic>;
      return (data['authUrl'] ?? '').toString();
    } catch (e) {
      _logger.e('Error getting GitHub authorize URL: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> getGithubConnectionStatus() async {
    try {
      final response = await _apiService.get('/github-auth/status');
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error checking GitHub connection status: $e');
      rethrow;
    }
  }

  Future<void> disconnectGithub() async {
    try {
      await _apiService.post('/github-auth/disconnect', data: {});
    } catch (e) {
      _logger.e('Error disconnecting GitHub account: $e');
      rethrow;
    }
  }

  // ========== SCREENSHOT / SKETCH ==========

  Future<Map<String, dynamic>> analyzeScreenshot(
    File file, {
    String? notes,
  }) async {
    try {
      final fileName = file.path.split('/').last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });
      final response =
          await _apiService.post('/ai/screenshot/analyze', data: formData);
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error analyzing screenshot: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> analyzeSketch(
    File sketchFile, {
    String? notes,
  }) async {
    try {
      final fileName = sketchFile.path.split('/').last;
      final formData = FormData.fromMap({
        'file':
            await MultipartFile.fromFile(sketchFile.path, filename: fileName),
        if (notes != null && notes.trim().isNotEmpty) 'notes': notes.trim(),
      });
      final response =
          await _apiService.post('/ai/sketch/analyze', data: formData);
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error analyzing sketch: $e');
      rethrow;
    }
  }

  Future<Map<String, dynamic>> applyScreenshotWorkflow({
    required String name,
    required Map<String, dynamic> analysis,
    Map<String, dynamic>? workflow,
    List<Map<String, dynamic>>? corrections,
  }) async {
    try {
      final response = await _apiService.post(
        '/ai/screenshot/apply',
        data: {
          'name': name,
          'analysis': analysis,
          if (workflow != null) 'workflow': workflow,
          if (corrections != null) 'corrections': corrections,
        },
      );
      return Map<String, dynamic>.from(response.data as Map);
    } catch (e) {
      _logger.e('Error applying screenshot/sketch workflow: $e');
      rethrow;
    }
  }

  // ========== VERSIONING ==========

  Future<List<WorkflowVersionModel>> getWorkflowVersionHistory(
      String workflowId) async {
    try {
      final response = await _apiService.get('/workflows/$workflowId/versions');
      final root = response.data as Map<String, dynamic>;
      final data = root['data'];
      if (data is! Map<String, dynamic>) return [];
      final versions = data['versions'];
      if (versions is! List) return [];
      return versions
          .whereType<Map>()
          .map((e) =>
              WorkflowVersionModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      _logger.e('Error fetching workflow version history: $e');
      rethrow;
    }
  }

  Future<WorkflowModel> restoreWorkflowVersion({
    required String workflowId,
    required String versionId,
  }) async {
    try {
      final response = await _apiService.post(
        '/workflows/$workflowId/versions/$versionId/restore',
        data: {},
      );
      final root = response.data as Map<String, dynamic>;
      final workflowPayload = root['workflow'];
      if (workflowPayload is! Map<String, dynamic>) {
        throw Exception('Invalid workflow payload after restore');
      }
      return WorkflowModel.fromJson(workflowPayload);
    } catch (e) {
      _logger.e('Error restoring workflow version: $e');
      rethrow;
    }
  }

  // ========== CREDENTIALS ==========

  Future<List<N8nCredentialModel>> getN8nCredentials() async {
    try {
      final response = await _apiService.get('/workflows/n8n/credentials');
      final data = response.data;
      if (data is! List) return [];
      return data
          .whereType<Map>()
          .map((e) => N8nCredentialModel.fromJson(Map<String, dynamic>.from(e)))
          .toList();
    } catch (e) {
      _logger.e('Error fetching n8n credentials: $e');
      rethrow;
    }
  }

  Future<void> deleteN8nCredential(String credentialId) async {
    try {
      await _apiService.delete('/workflows/n8n/credentials/$credentialId');
    } catch (e) {
      _logger.e('Error deleting n8n credential: $e');
      rethrow;
    }
  }

  // ========== RAG & KNOWLEDGE BASE ==========

  /// Obtenir la base de connaissances d'un workflow
  Future<KnowledgeBaseModel?> getKnowledgeBase(String workflowId) async {
    try {
      final response =
          await _apiService.get('/rag/knowledge-bases/workflow/$workflowId');
      if (response.data['knowledgeBase'] == null) return null;
      return KnowledgeBaseModel.fromJson(response.data['knowledgeBase']);
    } catch (e) {
      _logger.e('Error fetching knowledge base: $e');
      return null;
    }
  }

  /// Créer une base de connaissances
  Future<KnowledgeBaseModel> createKnowledgeBase({
    required String workflowId,
    required String name,
    String? description,
  }) async {
    try {
      final response = await _apiService.post('/rag/knowledge-bases', data: {
        'workflowId': workflowId,
        'name': name,
        'description': description,
      });
      return KnowledgeBaseModel.fromJson(response.data['knowledgeBase']);
    } catch (e) {
      _logger.e('Error creating knowledge base: $e');
      rethrow;
    }
  }

  /// Uploader un fichier dans la base de connaissances
  Future<void> uploadFile(String kbId, File file) async {
    try {
      final fileName = file.path.split('/').last;
      final formData = FormData.fromMap({
        'file': await MultipartFile.fromFile(file.path, filename: fileName),
      });

      await _apiService.post('/rag/knowledge-bases/$kbId/files',
          data: formData);
    } catch (e) {
      _logger.e('Error uploading file to KB: $e');
      rethrow;
    }
  }

  /// Supprimer un fichier de la base de connaissances
  Future<void> deleteFile(String kbId, String fileId) async {
    try {
      await _apiService.delete('/rag/knowledge-bases/$kbId/files/$fileId');
    } catch (e) {
      _logger.e('Error deleting file from KB: $e');
      rethrow;
    }
  }
}
