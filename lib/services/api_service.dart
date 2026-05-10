/// Service API pour communiquer avec le backend
/// Centralise toutes les requêtes HTTP

import 'dart:convert';
import 'package:http/http.dart' as http;
import 'package:dio/dio.dart';

import '../models/auth_request_model.dart';
import '../models/auth_response_model.dart';
import '../models/nft_model.dart';
import '../models/web3_models.dart';

import 'package:flutter/foundation.dart';
import 'package:flutter_dotenv/flutter_dotenv.dart';
import 'package:logger/logger.dart';
import 'local_storage_service.dart';

class ApiService {
  static final ApiService _instance = ApiService._internal();
  late Dio _dio;
  late Logger _logger;
  late LocalStorageService _storageService;
  late String _baseUrl;
  late List<String> _baseUrlCandidates;
  String? _lastConnectivityFailureSummary;

  String get baseUrl => _baseUrl;

  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    _logger = Logger();
    _setupDio();
  }

  void _setupDio() {
    _baseUrlCandidates = _resolveBaseUrlCandidates();
    _baseUrl = _baseUrlCandidates.first;
    _logger.i('API Base URL candidates: ${_baseUrlCandidates.join(' ')}');
    _logger.i('API Base URL: $baseUrl');
    _dio = Dio(BaseOptions(
      baseUrl: baseUrl,
      connectTimeout: const Duration(seconds: 10),
      sendTimeout: const Duration(seconds: 30),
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
          _lastConnectivityFailureSummary = null;
          _logger.i('Response: ${response.statusCode}');
          return handler.next(response);
        },
        onError: (error, handler) async {
          _logger.e(
            'Error [${error.type}] on ${error.requestOptions.method} ${error.requestOptions.baseUrl}${error.requestOptions.path}: ${error.message}',
          );

          if (_isRecoverableNetworkError(error) &&
              error.requestOptions.extra['_base_url_retry'] != true) {
            final recovered = await _retryWithAlternateBaseUrl(error);
            if (recovered != null) {
              return handler.resolve(recovered);
            }
          }

          // Gérer les erreurs 401 (Unauthorized)
          if (error.response?.statusCode == 401 && 
              error.requestOptions.path != '/auth/login' && 
              error.requestOptions.path != '/auth/refresh') {
            final refreshToken = await _storageService?.getRefreshToken();
            if (refreshToken != null) {
              try {
                _logger.i('Attempting to refresh token...');
                // Create a temporary Dio instance to avoid interceptor loops
                final refreshDio = Dio(BaseOptions(baseUrl: baseUrl));
                final refreshResponse = await refreshDio.post(
                  '/auth/refresh',
                  data: {'refresh_token': refreshToken},
                );
                
                if (refreshResponse.statusCode == 200 || refreshResponse.statusCode == 201) {
                  final newAccessToken = refreshResponse.data['access_token'];
                  final newRefreshToken = refreshResponse.data['refresh_token'] ?? refreshToken;
                  await _storageService?.saveTokens(newAccessToken, newRefreshToken);
                  
                  // Retry the original request
                  final opts = Options(
                    method: error.requestOptions.method,
                    headers: {
                      ...error.requestOptions.headers,
                      'Authorization': 'Bearer $newAccessToken',
                    },
                  );
                  final cloneReq = await _dio.request(
                    error.requestOptions.path,
                    options: opts,
                    data: error.requestOptions.data,
                    queryParameters: error.requestOptions.queryParameters,
                  );
                  return handler.resolve(cloneReq);
                }
              } catch (e) {
                _logger.e('Failed to refresh token: $e');
                // Refresh token expired or invalid, clear everything
                await _storageService?.clearTokens();
              }
            }
          }
          return handler.next(error);
        },
      ),
    );
  }

  bool _isRecoverableNetworkError(DioException error) {
    return error.type == DioExceptionType.connectionError ||
        error.type == DioExceptionType.connectionTimeout;
  }

  Future<Response<dynamic>?> _retryWithAlternateBaseUrl(
      DioException error) async {
    final current = _dio.options.baseUrl;
    final attempted = <String>[current];
    final alternates =
        _baseUrlCandidates.where((candidate) => candidate != current).toList();

    for (final candidate in alternates) {
      attempted.add(candidate);
      try {
        final request = error.requestOptions;
        final retried = request.copyWith(
          baseUrl: candidate,
          connectTimeout: const Duration(seconds: 3),
          extra: {
            ...request.extra,
            '_base_url_retry': true,
          },
        );
        final response = await _dio.fetch<dynamic>(retried);
        _dio.options.baseUrl = candidate;
        _baseUrl = candidate;
        _lastConnectivityFailureSummary = null;
        _logger.w('Switched API Base URL to fallback: $candidate');
        return response;
      } catch (retryError) {
        if (retryError is DioException) {
          _logger.w(
            'Fallback failed [$candidate] (${retryError.type}): ${retryError.message}',
          );
        }
        continue;
      }
    }

    _lastConnectivityFailureSummary = attempted.join(', ');
    _logger.e(
      'All API candidates failed for ${error.requestOptions.method} ${error.requestOptions.path}. Tried: $_lastConnectivityFailureSummary',
    );
    return null;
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

  /// RafraÃ®chir le token d'accÃ¨s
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

  /// DÃ©connexion utilisateur
  Future<void> logout() async {
    try {
      await _dio.post('/auth/logout');
    } on DioException catch (e) {
      // Pour le logout, on ignore les erreurs 401 (token expirÃ©/invalide)
      // car le but est d'invalider le token cÃ´tÃ© serveur
      if (e.response?.statusCode == 401) {
        _logger.w('Token already invalidated (401), proceeding with logout');
        return;
      }
      _logger.e('Logout error: ${e.message}');
      throw _handleError(e);
    }
  }

  // ========== UTILISATEUR ==========

  /// Obtenir le profil de l'utilisateur connectÃ©
  Future<Map<String, dynamic>> getCurrentUser() async {
    try {
      final response = await _dio.get('/users/me');
      return response.data;
    } on DioException catch (e) {
      _logger.e('Get user error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Mettre Ã  jour le profil utilisateur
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
    required int supply,
    required bool singleImage,
    required String modelId,
    required String provider,
    String? apiKey,
    String? style,
    String? referenceImage,
  }) async {
    try {
      final response = await _dio.post(
        '/nft/generate',
        data: {
          'prompt': prompt,
          'supply': supply,
          'singleImage': singleImage,
          'modelId': modelId,
          'provider': provider,
          if (apiKey != null && apiKey.isNotEmpty) 'apiKey': apiKey,
          if (style != null && style != 'none') 'styles': [style],
          if (referenceImage != null) 'referenceImage': referenceImage,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Generate NFT error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get job status for NFT generation polling
  Future<NFTJobStatus> getNFTJobStatus(String jobId) async {
    try {
      final response = await _dio.get('/nft/jobs/$jobId');
      return NFTJobStatus.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _logger.e('Get job status error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get a single NFT by ID
  Future<GeneratedNFT> getNFTById(String id) async {
    try {
      final response = await _dio.get('/nft/$id');
      return GeneratedNFT.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _logger.e('Get NFT by ID error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Mint an NFT on Hedera (server-side, costs 2 PCTT)
  Future<MintResult> mintNFTHedera(String id, {String? accountId}) async {
    try {
      final response = await _dio.post(
        '/nft/$id/mint',
        data: accountId != null ? {'accountId': accountId} : {},
        options: Options(
          receiveTimeout: const Duration(seconds: 120),
          sendTimeout: const Duration(seconds: 120),
        ),
      );
      return MintResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _logger.e('Mint NFT Hedera error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Mint an NFT on EVM (server-side, costs 50 PCTT)
  Future<MintResult> mintNFTEvm(String id) async {
    try {
      final response = await _dio.post(
        '/nft/$id/evm-mint',
        options: Options(
          receiveTimeout: const Duration(seconds: 120),
          sendTimeout: const Duration(seconds: 120),
        ),
      );
      return MintResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _logger.e('Mint NFT EVM error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Mint an NFT on Solana (server-side, costs 1 PCTT)
  Future<MintResult> mintNFTSolana(String id) async {
    try {
      final response = await _dio.post(
        '/nft/$id/solana-server-mint',
        options: Options(
          receiveTimeout: const Duration(seconds: 120),
          sendTimeout: const Duration(seconds: 120),
        ),
      );
      return MintResult.fromJson(response.data as Map<String, dynamic>);
    } on DioException catch (e) {
      _logger.e('Mint NFT Solana error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Update NFT metadata (name, description, attributes)
  Future<Map<String, dynamic>> updateNFTMetadata(
    String id, {
    String? name,
    String? description,
    List<NFTAttribute>? attributes,
  }) async {
    try {
      final response = await _dio.patch(
        '/nft/$id/metadata',
        data: {
          if (name != null) 'name': name,
          if (description != null) 'description': description,
          if (attributes != null)
            'attributes': attributes.map((a) => a.toJson()).toList(),
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Update NFT metadata error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Transfer NFT to user's permanent collection
  Future<Map<String, dynamic>> transferNFTToCollection(String id) async {
    try {
      final response = await _dio.post('/nft/$id/transfer');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Transfer NFT error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Delete an NFT
  Future<Map<String, dynamic>> deleteNFT(String id) async {
    try {
      final response = await _dio.delete('/nft/$id');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Delete NFT error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Poll multiple job IDs until complete
  Stream<GeneratedNFT> pollNFTJobs(List<String> jobIds) async* {
    var pending = [...jobIds];
    
    while (pending.isNotEmpty) {
      await Future.delayed(const Duration(seconds: 2));
      
      for (var i = pending.length - 1; i >= 0; i--) {
        try {
          final status = await getNFTJobStatus(pending[i]);
          
          if (status.isCompleted && status.result != null) {
            yield status.result!;
            pending.removeAt(i);
          } else if (status.isFailed) {
            _logger.e('NFT generation failed for job ${pending[i]}: ${status.failedReason}');
            pending.removeAt(i);
          }
        } catch (e) {
          _logger.e('Polling error for job ${pending[i]}: $e');
        }
      }
    }
  }

  /// Get current user's PCTT balance (on-chain)
  Future<int> getMyPctBalance() async {
    try {
      // 1. Fetch user profile to get the linked wallet address
      final profileRes = await _dio.get('/users/me');
      final data = profileRes.data;

      if (data == null || data['walletAddress'] == null || (data['walletAddress'] as String).isEmpty) {
        // Fallback to legacy balance if no wallet is linked
        if (data != null) {
          final legacyBalance = data['pcttBalance'] ?? data['pctBalance'] ?? data['credits'] ?? 0;
          if (legacyBalance is int) return legacyBalance;
          if (legacyBalance is num) return legacyBalance.toInt();
        }
        return 0;
      }

      final accountId = data['walletAddress'] as String;

      // 2. Fetch the on-chain balance for that account
      final balanceRes = await _dio.get('/exchange/balance/$accountId');
      final balanceData = balanceRes.data;
      
      if (balanceData != null && balanceData['pcttBalance'] != null) {
        final balance = balanceData['pcttBalance'];
        if (balance is int) return balance;
        if (balance is num) return balance.toInt();
      }
      return 0;
    } on DioException catch (e) {
      _logger.e('Get PCTT balance error: ${e.message}');
      return 0;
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

  /// VÃ©rifier une signature Web3 et s'authentifier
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

  /// Obtenir un nonce pour lier un wallet au compte connectÃ©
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

  /// VÃ©rifier une signature Web3 et lier le wallet au compte connectÃ©
  Future<Map<String, dynamic>> verifyWalletLink(
      Web3VerifyRequest request) async {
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

  /// Link a Hedera accountId (from HashPack) to the authenticated user
  Future<Map<String, dynamic>> linkHederaWallet(String accountId) async {
    try {
      final response = await _dio.post(
        '/users/link-hedera-wallet',
        data: {'accountId': accountId},
      );
      return response.data;
    } on DioException catch (e) {
      _logger.e('Link Hedera wallet error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// DÃ©lier le wallet du compte connectÃ©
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

  /// Effectuer une requÃªte GET gÃ©nÃ©rique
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

  /// Generate smart contract using AI â€” end-to-end pipeline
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
          receiveTimeout:
              const Duration(seconds: 120), // AI generation can take time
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
      throw Exception(
          'Stream init failed (${initResponse.statusCode}): ${initResponse.body}');
    }
    final jobId = (jsonDecode(initResponse.body)
        as Map<String, dynamic>)['jobId'] as String;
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

  /// Effectuer une requÃªte PUT gÃ©nÃ©rique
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

  /// Effectuer une requÃªte PATCH gÃ©nÃ©rique
  Future<Response> patch(String path, {dynamic data}) async {
    try {
      return await _dio.patch(path, data: data);
    } on DioException catch (e) {
      _logger.e('PATCH request error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Select best template based on analysis
  Future<Map<String, dynamic>> selectTemplate(
      Map<String, dynamic> analysis) async {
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
  Future<Map<String, dynamic>> fillTemplate(
      String templateId, Map<String, dynamic> parameters) async {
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

  /// Effectuer une requÃªte DELETE gÃ©nÃ©rique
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

  // â”€â”€ Contract History â”€â”€

  /// List all contracts (paginated)
  Future<Map<String, dynamic>> getContracts(
      {int limit = 20, int skip = 0}) async {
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
  Future<Map<String, dynamic>> auditContract(String code,
      {String? contractName}) async {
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
  Future<Map<String, dynamic>> getAuditHistory(
      {int limit = 20, int skip = 0}) async {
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
  Future<Map<String, dynamic>> aiEdit(String code, String instruction,
      {String? selection}) async {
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
          if (chain != null && chain.isNotEmpty && chain != 'All')
            'chain': chain,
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
          'error':
              'Deployment timeout (>90s). Backend may be slow or unreachable.',
        };
      }
      if (e.response?.data is Map) {
        return {
          'success': false,
          'error': e.response?.data['error'] ??
              e.response?.data['message'] ??
              e.message,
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
          if (customInstructions != null)
            'customInstructions': customInstructions,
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

  /// Get deployment info for a target chain (EVM = direct deploy, non-EVM = guided)
  Future<Map<String, dynamic>> getDeploymentInfo(String chain) async {
    try {
      final response = await _dio.get(
        '/migration/deploy-info',
        queryParameters: {'chain': chain},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Deploy info error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Deploy a migrated contract (EVM chains = direct, non-EVM = guide)
  Future<Map<String, dynamic>> deployMigratedContract({
    String? migrationId,
    required String migratedCode,
    required String targetChain,
    String? network,
    String? privateKey,
    List<dynamic>? constructorArgs,
  }) async {
    try {
      final response = await _dio.post(
        '/migration/deploy',
        data: {
          if (migrationId != null) 'migrationId': migrationId,
          'migratedCode': migratedCode,
          'targetChain': targetChain,
          if (network != null) 'network': network,
          if (privateKey != null) 'privateKey': privateKey,
          if (constructorArgs != null) 'constructorArgs': constructorArgs,
        },
        options: Options(receiveTimeout: const Duration(seconds: 120)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Deploy contract error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get all deployable networks
  Future<Map<String, dynamic>> getDeployableNetworks() async {
    try {
      final response = await _dio.get('/migration/deploy-networks');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Deploy networks error: ${e.message}');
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
          if (fixedVulnerabilities != null)
            'fixedVulnerabilities': fixedVulnerabilities,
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
          if (chain != null && chain.isNotEmpty && chain != 'All')
            'chain': chain,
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
      final data = error.response?.data;
      String message = 'An error occurred';
      if (data is Map<String, dynamic>) {
        final rawMessage = data['message'];
        if (rawMessage is String) {
          message = rawMessage;
        } else if (rawMessage is List && rawMessage.isNotEmpty) {
          message = rawMessage.first.toString();
        } else if (data['error'] is String) {
          message = data['error'] as String;
        } else {
          message = data.toString();
        }
      } else if (data is String && data.isNotEmpty) {
        message = data;
      }
      return Exception(message);
    } else if (error.type == DioExceptionType.connectionError) {
      final tried = _lastConnectivityFailureSummary;
      return Exception(
          'API unreachable from this device. Verify backend is running on 0.0.0.0:3001, firewall allows port 3001, and set API_BASE_URL / API_BASE_URL_ANDROID in .env. ${tried != null ? 'Tried: $tried' : ''}');
    } else if (error.type == DioExceptionType.connectionTimeout) {
      final tried = _lastConnectivityFailureSummary;
      return Exception(
          'Connection timeout to API server. Verify backend is running on 0.0.0.0:3001, same network routing, and firewall rules. ${tried != null ? 'Tried: $tried' : 'Current base URL: $baseUrl'}');
    } else if (error.type == DioExceptionType.receiveTimeout) {
      return Exception('Request timed out');
    } else {
      return Exception(error.message ?? 'Unknown network error');
    }
  }

  /// Credit PCT tokens to current user (after HBAR purchase)
  Future<Map<String, dynamic>> creditCoins(int amount) async {
    try {
      final response = await _dio.post(
        '/users/credit-coins',
        data: {'amount': amount},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Credit coins error: ${e.message}');
      return {'success': false, 'error': e.message ?? 'Credit failed'};
    }
  }

  /// Deduct PCT tokens from current user (after contract generation)
  Future<Map<String, dynamic>> deductCoins(int amount, {String reason = 'contract-generation'}) async {
    try {
      final response = await _dio.post(
        '/users/deduct-coins',
        data: {'amount': amount, 'reason': reason},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Deduct coins error: ${e.message}');
      return {'success': false, 'error': e.message ?? 'Deduction failed'};
    }
  }

  /// Get treasury account ID for token purchases
  Future<String?> getTreasuryAccountId() async {
    try {
      final response = await _dio.get('/deployment/treasury');
      return response.data['treasuryAccountId'] as String?;
    } on DioException catch (e) {
      _logger.e('Treasury error: ${e.message}');
      return null;
    }
  }

  /// Get full treasury info (accountId + EVM address) for wallet transactions
  Future<Map<String, dynamic>?> getTreasuryInfo() async {
    try {
      final response = await _dio.get('/deployment/treasury');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Treasury info error: ${e.message}');
      return null;
    }
  }

  // ========== EXCHANGE (HBAR ↔ PCTT) ==========

  /// Confirm HBAR→PCTT buy after user signed the HBAR transfer in HashPack
  Future<Map<String, dynamic>> confirmBuy({
    required String hbarTxId,
    required double amountHbar,
    required String userAccountId,
  }) async {
    try {
      final response = await _dio.post(
        '/exchange/confirm-buy',
        data: {
          'hbarTxId': hbarTxId,
          'amountHbar': amountHbar,
          'userAccountId': userAccountId,
        },
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Confirm buy error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get current exchange rate (HBAR→PCTT)
  Future<Map<String, dynamic>?> getExchangeRate() async {
    try {
      final response = await _dio.get('/exchange/rate');
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Exchange rate error: ${e.message}');
      return null;
    }
  }

  // ========== BUDGET GUARD ==========

  /// Estimate the coin cost for a given prompt
  Future<Map<String, dynamic>> estimateCost(String prompt) async {
    try {
      final response = await _dio.post(
        '/budget-guard/estimate',
        data: {'prompt': prompt},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Budget estimate error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Validate a budget against estimated cost
  Future<Map<String, dynamic>> validateBudget(String prompt, int maxBudget) async {
    try {
      final response = await _dio.post(
        '/budget-guard/validate',
        data: {'prompt': prompt, 'maxBudget': maxBudget},
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Budget validate error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Run budget-guarded generation (synchronous)
  Future<Map<String, dynamic>> generateWithBudget(
    String prompt,
    int maxBudget, {
    String executionMode = 'safe',
    int maxIterations = 3,
  }) async {
    try {
      final response = await _dio.post(
        '/budget-guard/generate',
        data: {
          'prompt': prompt,
          'maxBudget': maxBudget,
          'executionMode': executionMode,
          'maxIterations': maxIterations,
        },
        options: Options(receiveTimeout: const Duration(seconds: 300)),
      );
      return response.data as Map<String, dynamic>;
    } on DioException catch (e) {
      _logger.e('Budget generate error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Init budget-guarded SSE streaming job
  Future<String> initBudgetStream(
    String prompt,
    int maxBudget, {
    String executionMode = 'safe',
    int maxIterations = 3,
  }) async {
    try {
      final response = await _dio.post(
        '/budget-guard/stream/init',
        data: {
          'prompt': prompt,
          'maxBudget': maxBudget,
          'executionMode': executionMode,
          'maxIterations': maxIterations,
        },
      );
      return response.data['jobId'] as String;
    } on DioException catch (e) {
      _logger.e('Budget stream init error: ${e.message}');
      throw _handleError(e);
    }
  }

  /// Get budget stream SSE URL
  String getBudgetStreamUrl(String jobId) => '$_baseUrl/budget-guard/stream/$jobId';

  List<String> _resolveBaseUrlCandidates() {
    final candidates = <String>[];
    final envBaseUrl = dotenv.env['API_BASE_URL']?.trim();
    final androidOverride = dotenv.env['API_BASE_URL_ANDROID']?.trim();

    String normalize(String value) {
      final parsed = Uri.tryParse(value);
      if (parsed == null || parsed.host.isEmpty) return value;
      final hasApiPath = parsed.path.endsWith('/api');
      final normalizedPath = hasApiPath
          ? parsed.path
          : (parsed.path.isEmpty ? '/api' : '${parsed.path}/api');
      final normalized = parsed.replace(path: normalizedPath);
      return normalized.toString().replaceAll(RegExp(r'/$'), '');
    }

    void addCandidate(String? value) {
      final v = value?.trim();
      if (v == null || v.isEmpty) return;
      final normalized = normalize(v);
      if (!candidates.contains(normalized)) {
        candidates.add(normalized);
      }
    }

    if (kIsWeb) {
      addCandidate(envBaseUrl);
      addCandidate('http://localhost:3001/api');
      addCandidate('http://127.0.0.1:3001/api');
      return candidates;
    }

    if (defaultTargetPlatform == TargetPlatform.android) {
      addCandidate(androidOverride);
      // Real device on same Wi-Fi network — use Mac's local IP
      addCandidate('http://192.168.1.187:3001/api');
      // Android emulator maps host loopback to 10.0.2.2
      addCandidate('http://10.0.2.2:3001/api');
      // Genymotion emulator mapping
      addCandidate('http://10.0.3.2:3001/api');
      addCandidate('http://127.0.0.1:3001/api');
      addCandidate('http://localhost:3001/api');
      addCandidate(envBaseUrl);
      return candidates;
    }

    // iOS simulator can access host machine via localhost.
    addCandidate(envBaseUrl);
    addCandidate('http://localhost:3001/api');
    addCandidate('http://127.0.0.1:3001/api');
    return candidates;
  }
}
