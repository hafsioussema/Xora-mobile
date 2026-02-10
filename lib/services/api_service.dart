/// Service API pour communiquer avec le backend
/// Centralise toutes les requêtes HTTP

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

  final String baseUrl = kIsWeb
      ? 'http://localhost:3001/api' // <-- must match the browser's URL
      : 'http://192.168.1.5:3001/api';
  factory ApiService() {
    return _instance;
  }

  ApiService._internal() {
    _logger = Logger();
    _setupDio();
  }

  void _setupDio() {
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

  // ========== HELPERS ==========

  Future<String?> _getAccessToken() async {
    return await _storageService.getAccessToken();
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
