/// Service API pour communiquer avec le backend
/// Centralise toutes les requêtes HTTP

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import '../models/auth_request_model.dart';
import '../models/auth_response_model.dart';
import '../models/web3_models.dart';
import 'local_storage_service.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  late Dio _dio;
  late Logger _logger;
  late LocalStorageService _storageService;

  // For iOS Simulator: use localhost or 127.0.0.1
  // For Android Emulator: use 10.0.2.2
  // For Physical Device: use your computer's local IP (192.168.1.124)
  final String baseUrl = kIsWeb
      ? 'http://localhost:3001/api'
      : (defaultTargetPlatform == TargetPlatform.android
          ? 'http://192.168.1.121:3001/api' // Physical Device
          : 'http://127.0.0.1:3001/api'); // iOS Simulator uses localhost
  
  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    _logger = Logger();
    _setupDio();
  }

  void _setupDio() {
    _logger.i('🌐 API Base URL: $baseUrl');
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 30),
      receiveTimeout: const Duration(seconds: 30),
      headers: {
        'Content-Type': 'application/json',
        'Accept': 'application/json',
      },
    ));

    // Interceptor pour ajouter le token
    _dio.interceptors.add(
      InterceptorsWrapper(
        onRequest: (options, handler) async {
          final token = await _getAccessToken();
          if (token != null) {
            options.headers['Authorization'] = 'Bearer $token';
          }
          return handler.next(options);
        },
        onResponse: (response, handler) {
          _logger.i('Response: ${response.statusCode}');
          return handler.next(response);
        },
        onError: (error, handler) async {
          _logger.e('Error: ${error.message}');

          // Gérer les erreurs 401 (Unauthorized)
          if (error.response?.statusCode == 401) {
            return handler.next(error);
          }
          return handler.next(error);
        },
      ),
    );
  }

  void setStorageService(LocalStorageService storageService) {
    _storageService = storageService;
  }

  // ========== AUTHENTIFICATION ==========

  /// Enregistrer un nouvel utilisateur
  Future<AuthResponse> register(RegisterRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/register',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      _logger.e('Register error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Connexion utilisateur
  Future<AuthResponse> login(LoginRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/login',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      _logger.e('Login error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Rafraîchir le token d'accès
  Future<Map<String, dynamic>> refreshToken(String refreshToken) async {
    try {
      final response = await _dio.post(
        '/auth/refresh',
        data: RefreshTokenRequest(refreshToken: refreshToken).toJson(),
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Refresh token error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Déconnexion utilisateur
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException catch (e) {
      // Pour le logout, on ignore les erreurs 401 (token expiré/invalide)
      // car le but est d'invalider le token côté serveur
      if (e.response?.statusCode == 401) {
        _logger.w('Token already invalidated (401), proceeding with logout');
        return;
      }
      _logger.e('Logout error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== UTILISATEUR ==========

  /// Obtenir le profil de l'utilisateur connecté
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await _dio.get('/users/me');
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get user error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Mettre à jour le profil utilisateur
  Future<Map<String, dynamic>> updateProfile(Map<String, dynamic> data) async {
    try {
      final response = await _dio.put('/users/profile', data: data);
      return response.data;
    } on DioException catch (e) {
      _logger.e('Update profile error: ${e.message}');
      throw _handleError(e);
    }
  }
  
  /// Obtenir les NFTs de l'utilisateur
  Future<List<dynamic>> getUserNFTs() async {
    try {
      final response = await _dio.get('/nft/user');
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      _logger.e('Get user NFTs error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Obtenir les NFTs pour le flux Explore
  Future<List<dynamic>> getExploreNFTs() async {
    try {
      final response = await _dio.get('/nft/explore');
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      _logger.e('Get explore NFTs error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Generate a new NFT
  Future<Map<String, dynamic>> generateNFT({
    required String prompt,
    required String type,
    required String modelId,
    required String provider,
    String? apiKey,
    String? style,
  }) async {
    try {
      final response = await _dio.post(
        '/nft/generate',
        data: {
          'prompt': prompt,
          'type': type,
          'modelId': modelId,
          'provider': provider,
          if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
          if (style != null && style != 'none') 'style': style,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Generate NFT error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== WEB3 AUTHENTICATION ==========

  /// Obtenir un nonce pour l'authentification Web3
  Future<Web3NonceResponse> getWeb3Nonce(String walletAddress) async {
    try {
      final response = await _dio.get(
        '/auth/web3/nonce',
        queryParameters: {'walletAddress': walletAddress},
      );
      return Web3NonceResponse.fromJson(response.data);
    } on DioException catch (e) {
      _logger.e('Get Web3 nonce error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Vérifier une signature Web3 et s'authentifier
  Future<AuthResponse> verifyWeb3Signature(Web3VerifyRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/web3/verify',
        data: request.toJson(),
      );
      return AuthResponse.fromJson(response.data);
    } on DioException catch (e) {
      _logger.e('Verify Web3 signature error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== WALLET LINKING (FLOW A) ==========

  /// Obtenir un nonce pour lier un wallet au compte connecté
  Future<Web3NonceResponse> getWalletLinkNonce(String walletAddress) async {
    try {
      final response = await _dio.get(
        '/auth/wallet/nonce',
        queryParameters: {'walletAddress': walletAddress},
      );
      return Web3NonceResponse.fromJson(response.data);
    } on DioException catch (e) {
      _logger.e('Get wallet link nonce error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Vérifier une signature Web3 et lier le wallet au compte connecté
  Future<Map<String, dynamic>> verifyWalletLink(Web3VerifyRequest request) async {
    try {
      final response = await _dio.post(
        '/auth/wallet/verify',
        data: request.toJson(),
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Verify wallet link error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Délier le wallet du compte connecté
  Future<Map<String, dynamic>> unlinkWallet() async {
    try {
      final response = await _dio.post('/auth/wallet/disconnect');
      return response.data;
    } on DioException catch (e) {
      _logger.e('Unlink wallet error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== ANALYSIS ==========

  /// Analyze smart contract intent
  Future<Map<String, dynamic>> analyzeIntent(String prompt) async {
    try {
      final response = await _dio.post(
        '/analysis/intent',
        data: {'prompt': prompt},
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Analyze intent error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== GENERIC REST METHODS ==========

  /// Effectuer une requête GET générique
  Future<Response> get(String path,
      {Map<String, dynamic>? queryParameters}) async {
    try {
      return await _dio.get(path, queryParameters: queryParameters);
    } on DioException catch (e) {
      _logger.e('GET request error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== AI CODE GENERATION (Phase 3) ==========

  /// Generate smart contract using AI — end-to-end pipeline
  /// POST /api/integration/analyze-and-generate
  Future<Map<String, dynamic>> generateSmartContract(
    String prompt, {
    int maxIterations = 3,
  }) async {
    try {
      final response = await _dio.post(
        '/integration/analyze-and-generate',
        data: {
          'prompt': prompt,
          'maxIterations': maxIterations,
        },
        options: Options(
          receiveTimeout: const Duration(seconds: 120), // AI generation can take time
        ),
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('AI Code Generation error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Generate smart contract with real-time SSE streaming.
  /// Yields events: { type: 'progress'|'complete'|'error', step, message, data? }
  ///
  /// Usage:
  ///   await for (final event in _apiService.generateSmartContractStream(prompt)) {
  ///     if (event['type'] == 'complete') { ... }
  ///   }
  Stream<Map<String, dynamic>> generateSmartContractStream(
    String prompt, {
    int maxIterations = 3,
  }) async* {
    final token = await _getAccessToken();
    final headers = <String, String>{
      'Content-Type': 'application/json',
      'Accept': 'application/json',
      if (token != null) 'Authorization': 'Bearer $token',
    };

    // Step 1: Init streaming job (authenticated POST)
    final initUri = Uri.parse('$baseUrl/integration/stream/init');
    final initResponse = await http.post(
      initUri,
      headers: headers,
      body: jsonEncode({'prompt': prompt, 'maxIterations': maxIterations}),
    );
    if (initResponse.statusCode != 200 && initResponse.statusCode != 201) {
      throw Exception('Stream init failed (${initResponse.statusCode}): ${initResponse.body}');
    }
    final jobId = (jsonDecode(initResponse.body) as Map<String, dynamic>)['jobId'] as String;
    _logger.i('🔑 SSE Stream job: $jobId');

    // Step 2: Connect to SSE stream (no auth — jobId is a one-time token)
    final sseUri = Uri.parse('$baseUrl/integration/stream/$jobId');
    final client = http.Client();
    try {
      final request = http.Request('GET', sseUri)
        ..headers['Accept'] = 'text/event-stream'
        ..headers['Cache-Control'] = 'no-cache';

      final streamed = await client.send(request);

      String buffer = '';
      await for (final chunk in streamed.stream.transform(utf8.decoder)) {
        buffer += chunk;
        final lines = buffer.split('\n');
        buffer = lines.last; // keep incomplete line in buffer

        for (final line in lines.sublist(0, lines.length - 1)) {
          if (line.startsWith('data: ')) {
            final dataStr = line.substring(6).trim();
            if (dataStr.isEmpty) continue;
            try {
              final event = jsonDecode(dataStr) as Map<String, dynamic>;
              yield event;
              if (event['type'] == 'complete' || event['type'] == 'error') {
                return;
              }
            } catch (_) {
              // ignore malformed events
            }
          }
        }
      }
    } finally {
      client.close();
    }
  }

  /// Effectuer une requête POST générique
  Future<Response> post(String path, {dynamic data}) async {
    try {
      return await _dio.post(path, data: data);
    } on DioException catch (e) {
      _logger.e('POST request error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== TEMPLATES ==========

  /// Get all templates
  Future<List<dynamic>> getTemplates() async {
    try {
      final response = await _dio.get('/templates');
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get templates error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Effectuer une requête PUT générique
  Future<Response> put(String path, {dynamic data}) async {
    try {
      return await _dio.put(path, data: data);
    } on DioException catch (e) {
      _logger.e('PUT request error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get template by ID
  Future<Map<String, dynamic>> getTemplateById(String id) async {
    try {
      final response = await _dio.get('/templates/$id');
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get template by id error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Effectuer une requête PATCH générique
  Future<Response> patch(String path, {dynamic data}) async {
    try {
      return await _dio.patch(path, data: data);
    } on DioException catch (e) {
      _logger.e('PATCH request error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Select best template based on analysis
  Future<Map<String, dynamic>> selectTemplate(Map<String, dynamic> analysis) async {
    try {
      final response = await _dio.post(
        '/templates/select',
        data: analysis,
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Select template error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Fill template with parameters to generate code
  Future<Map<String, dynamic>> fillTemplate(String templateId, Map<String, dynamic> parameters) async {
    try {
      final response = await _dio.post(
        '/templates/fill',
        data: {
          'templateId': templateId,
          'parameters': parameters,
        },
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Fill template error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Fill template with advanced options (features + compiler settings)
  Future<Map<String, dynamic>> fillTemplateAdvanced(
    String templateId,
    Map<String, dynamic> parameters,
    List<String> enabledFeatures,
    List<String> customEvents,
    Map<String, dynamic> options,
  ) async {
    try {
      final response = await _dio.post(
        '/templates/fill-advanced',
        data: {
          'templateId': templateId,
          'parameters': parameters,
          'enabledFeatures': enabledFeatures,
          'customEvents': customEvents,
          'options': options,
        },
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Fill template advanced error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Effectuer une requête DELETE générique
  Future<Response> delete(String path, {dynamic data}) async {
    try {
      return await _dio.delete(path, data: data);
    } on DioException catch (e) {
      _logger.e('DELETE request error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== HELPERS ==========

  Future<String?> _getAccessToken() async {
    return await _storageService.getAccessToken();
  }

  // ── Contract History ──

  /// List all contracts (paginated)
  Future<Map<String, dynamic>> getContracts({int limit = 20, int skip = 0}) async {
    try {
      final response = await _dio.get(
        '/contracts',
        queryParameters: {'limit': limit, 'skip': skip},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Get a single contract by ID
  Future<Map<String, dynamic>> getContractById(String contractId) async {
    try {
      final response = await _dio.get('/contracts/$contractId');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Search contracts
  Future<List<dynamic>> searchContracts(String query, {String? status}) async {
    try {
      final response = await _dio.post('/contracts/search', data: {
        'query': query,
        if (status != null) 'status': status,
      });
      return response.data as List<dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Delete a contract
  Future<void> deleteContract(String contractId) async {
    try {
      await _dio.post('/contracts/$contractId/delete');
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Get contract stats
  Future<Map<String, dynamic>> getContractStats() async {
    try {
      final response = await _dio.get('/contracts/stats');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ====== SECURITY AUDIT ======

  /// Run a security audit on Solidity code
  Future<Map<String, dynamic>> auditContract(String code, {String? contractName}) async {
    try {
      final response = await _dio.post(
        '/security-audit/audit',
        data: {
          'code': code,
          if (contractName != null) 'contractName': contractName,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Run audit on a stored contract by ID (persists result)
  Future<Map<String, dynamic>> auditStoredContract(String contractId) async {
    try {
      final response = await _dio.post(
        '/security-audit/audit/$contractId',
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Get audit history (contracts that have been audited)
  Future<Map<String, dynamic>> getAuditHistory({int limit = 20, int skip = 0}) async {
    try {
      final response = await _dio.get(
        '/security-audit/history',
        queryParameters: {'limit': limit, 'skip': skip},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ====== VISUAL EDITOR ======

  /// Parse Solidity code structure (functions, variables, events, etc.)
  Future<Map<String, dynamic>> parseStructure(String code) async {
    try {
      final response = await _dio.post(
        '/codegen/editor/parse-structure',
        data: {'code': code},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// AI-assisted code editing
  Future<Map<String, dynamic>> aiEdit(String code, String instruction, {String? selection}) async {
    try {
      final response = await _dio.post(
        '/codegen/editor/ai-edit',
        data: {
          'code': code,
          'instruction': instruction,
          if (selection != null) 'selection': selection,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  /// Quick compile check
  Future<Map<String, dynamic>> compileCheck(String code) async {
    try {
      final response = await _dio.post(
        '/codegen/editor/compile-check',
        data: {'code': code},
        options: Options(receiveTimeout: const Duration(seconds: 60)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      throw _handleError(e);
    }
  }

  // ====== MARKETPLACE ======

  /// Obtenir les listings natifs de la plateforme (Platform Tab)
  Future<Map<String, dynamic>> getPlatformListings({
    int page = 1,
    int limit = 20,
    String? chain,
    String? sortBy,
  }) async {
    try {
      final response = await _dio.get(
        '/marketplace/listings',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (chain != null && chain.isNotEmpty && chain != 'All') 'chain': chain,
          if (sortBy != null && sortBy.isNotEmpty) 'sortBy': sortBy,
        },
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get platform listings error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== DEPLOYMENT (Hedera Testnet) ==========

  /// Deploy a smart contract to Hedera testnet via service account
  Future<Map<String, dynamic>> deployContract({
    required String abi,
    required String bytecode,
    List<dynamic> constructorArgs = const [],
    String network = 'hedera-testnet',
    String? accountId,
  }) async {
    _logger.i('🚀 Deploying contract to $network');
    try {
      final response = await _dio.post(
        '/deployment/deploy',
        data: {
          'abi': abi,
          'bytecode': bytecode,
          'constructorArgs': constructorArgs,
          'network': network,
          'accountId': accountId,
        },
        options: Options(
          receiveTimeout: const Duration(seconds: 90),
          sendTimeout: const Duration(seconds: 15),
        ),
      );
      _logger.i('✅ Deployment response: ${response.statusCode}');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('❌ Deployment failed: ${e.message}');
      if (e.type == DioExceptionType.receiveTimeout) {
        return {
          'success': false,
          'error': 'Deployment timeout (>90s). Backend may be slow or unreachable.',
        };
      }
      if (e.response?.data is Map) {
        return {
          'success': false,
          'error': e.response?.data['error'] ?? e.response?.data['message'] ?? e.message,
        };
      }
      return {
        'success': false,
        'error': e.message ?? 'Deployment failed',
      };
    }
  }

  // ====== CROSS-CHAIN MIGRATION ======

  /// Full migration pipeline: translate contract from one chain to another
  Future<Map<String, dynamic>> migrateContract({
    required String sourceCode,
    required String targetChain,
    String? sourceChain,
    bool preserveComments = true,
    bool optimizeForTarget = true,
    bool includeTests = false,
    String? customInstructions,
  }) async {
    try {
      final response = await _dio.post(
        '/migration/migrate',
        data: {
          'sourceCode': sourceCode,
          'targetChain': targetChain,
          if (sourceChain != null) 'sourceChain': sourceChain,
          'preserveComments': preserveComments,
          'optimizeForTarget': optimizeForTarget,
          'includeTests': includeTests,
          if (customInstructions != null) 'customInstructions': customInstructions,
        },
        options: Options(receiveTimeout: const Duration(seconds: 180)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Migration error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Detect source blockchain from code
  Future<Map<String, dynamic>> detectChain(String sourceCode) async {
    try {
      final response = await _dio.post(
        '/migration/detect',
        data: {'sourceCode': sourceCode},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Chain detection error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Check compatibility between two chains
  Future<Map<String, dynamic>> checkCompatibility(
    String sourceChain,
    String targetChain, {
    String? sourceCode,
  }) async {
    try {
      final response = await _dio.post(
        '/migration/compatibility',
        data: {
          'sourceChain': sourceChain,
          'targetChain': targetChain,
          if (sourceCode != null) 'sourceCode': sourceCode,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Compatibility check error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get all supported blockchains
  Future<Map<String, dynamic>> getSupportedChains() async {
    try {
      final response = await _dio.get('/migration/chains');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Get chains error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ====== AI EDIT (for Audit Fix) ======

  /// AI-assisted code editing for fixing vulnerabilities
  Future<Map<String, dynamic>> aiEditCode(
    String code,
    String instruction, {
    Map<String, int>? selection,
  }) async {
    try {
      final response = await _dio.post(
        '/codegen/editor/ai-edit',
        data: {
          'code': code,
          'instruction': instruction,
          if (selection != null) 'selection': selection,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('AI Edit error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Re-audit with context about fixed vulnerabilities
  Future<Map<String, dynamic>> reAuditContract(
    String code, {
    String? contractName,
    bool forceRefresh = true,
    List<Map<String, String>>? fixedVulnerabilities,
  }) async {
    try {
      final response = await _dio.post(
        '/security-audit/audit',
        data: {
          'code': code,
          if (contractName != null) 'contractName': contractName,
          'forceRefresh': forceRefresh,
          if (fixedVulnerabilities != null) 'fixedVulnerabilities': fixedVulnerabilities,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Re-audit error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Obtenir les NFTs en live depuis d'autres plateformes (Live Market Tab)
  Future<Map<String, dynamic>> getLiveListings({
    int page = 1,
    int limit = 20,
    String? chain,
  }) async {
    try {
      final response = await _dio.get(
        '/marketplace/live-listings',
        queryParameters: {
          'page': page,
          'limit': limit,
          if (chain != null && chain.isNotEmpty && chain != 'All') 'chain': chain,
        },
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get live listings error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Update contract code in database
  Future<void> updateContractCode(
    String contractId,
    String code, {
    String? contractName,
  }) async {
    try {
      await _dio.put(
        '/contracts/$contractId/code',
        data: {
          'solidityCode': code,
          if (contractName != null) 'contractName': contractName,
        },
      );
    } on DioException catch (e) {
      _logger.e('Update contract code error: ${e.message}');
      throw _handleError(e);
    }
  }

  Exception _handleError(DioException error) {
    if (error.response != null) {
      final message =
          error.response?.data['message'] ?? 'Une erreur s\'est produite';
      return Exception(message);
    } else if (error.type == DioExceptionType.connectionTimeout) {
      return Exception('Délai d\'expiration de la connexion');
    } else if (error.type == DioExceptionType.receiveTimeout) {
      return Exception('Délai d\'expiration de la réception');
    } else {
      return Exception(error.message ?? 'Erreur réseau inconnue');
    }
  }
}
