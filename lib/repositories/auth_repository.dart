/// Repository d'authentification
/// Abstrait la logique d'accès aux données (API + Storage)

import 'dart:convert';
import 'package:flutter/material.dart';
import '../models/auth_request_model.dart';
import '../models/user_model.dart';
import '../services/api_service.dart';
import '../services/local_storage_service.dart';
import '../services/web3_auth_service.dart';

class AuthRepository {
  final ApiService _apiService = ApiService();
  final LocalStorageService _storageService = LocalStorageService();
  final Web3AuthService _web3Service = Web3AuthService();

  /// Enregistrer un nouvel utilisateur
  Future<UserModel> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? bio,
    String? walletAddress,
  }) async {
    final request = RegisterRequest(
      email: email,
      password: password,
      firstName: firstName,
      lastName: lastName,
      bio: bio,
      walletAddress: walletAddress,
    );

    final response = await _apiService.register(request);
    await _storageService.saveTokens(
      response.accessToken,
      response.refreshToken,
    );
    await _storageService.saveUserData(jsonEncode(response.user.toJson()));
    return response.user;
  }

  /// Connexion utilisateur
  Future<UserModel> login({
    required String email,
    required String password,
  }) async {
    final request = LoginRequest(email: email, password: password);
    final response = await _apiService.login(request);
    await _storageService.saveTokens(
      response.accessToken,
      response.refreshToken,
    );
    await _storageService.saveUserData(jsonEncode(response.user.toJson()));
    return response.user;
  }

  /// Déconnexion utilisateur
  Future<void> logout() async {
    try {
      // Notify server with a short timeout to prevent hanging the background process
      // We don't await this strictly before clearing storage to be fast
      await _apiService.logout().timeout(const Duration(seconds: 3));
    } catch (e) {
      // If server logout fails (network error, etc.), we still proceed to clear local data
      debugPrint('Server logout notification failed: $e');
    } finally {
      // Always clear local storage as the final source of truth for auth status on device
      await _storageService.clearAll();
    }
  }

  /// Récupérer l'utilisateur actuel
  Future<UserModel> getCurrentUser({bool forceRefresh = false}) async {
    if (!forceRefresh) {
      final userData = await _storageService.getUserData();
      if (userData != null) {
        final user = UserModel.fromJson(jsonDecode(userData));
        return user;
      }
    }

    final data = await _apiService.getCurrentUser();
    final user = UserModel.fromJson(data);
    await _storageService.saveUserData(jsonEncode(user.toJson()));
    return user;
  }

  /// Mettre à jour le profil utilisateur
  Future<UserModel> updateProfile({
    String? firstName,
    String? lastName,
    String? bio,
    String? walletAddress,
  }) async {
    final data = <String, dynamic>{};
    if (firstName != null) data['firstName'] = firstName;
    if (lastName != null) data['lastName'] = lastName;
    if (bio != null) data['bio'] = bio;
    if (walletAddress != null) data['walletAddress'] = walletAddress;

    final response = await _apiService.updateProfile(data);
    final user = UserModel.fromJson(response);
    await _storageService.saveUserData(jsonEncode(user.toJson()));
    return user;
  }

  /// Vérifier si l'utilisateur est authentifié
  Future<bool> isAuthenticated() async {
    return await _storageService.isAuthenticated();
  }

  /// Rafraîchir le token d'accès
  Future<void> refreshAccessToken() async {
    final refreshToken = await _storageService.getRefreshToken();
    if (refreshToken == null) {
      throw Exception('No refresh token available');
    }

    final response = await _apiService.refreshToken(refreshToken);
    await _storageService.updateAccessToken(response['access_token']);
  }

  // ========== WEB3 AUTHENTICATION ==========

  /// Connexion avec wallet Web3 (SIWE)
  Future<UserModel> loginWithWallet(BuildContext context) async {
    final response = await _web3Service.authenticateWithWallet(context);
    await _storageService.saveTokens(
      response.accessToken,
      response.refreshToken,
    );
    await _storageService.saveUserData(jsonEncode(response.user.toJson()));
    return response.user;
  }

  /// Déconnecter le wallet Web3
  Future<void> disconnectWallet() async {
    await _web3Service.disconnect();
  }

  /// Vérifier si un wallet est connecté
  bool get isWalletConnected => _web3Service.isConnected;

  /// Obtenir l'adresse du wallet connecté
  String? get connectedWalletAddress => _web3Service.connectedAddress;

  // ========== WALLET LINKING (FLOW A) ==========

  /// Lier un wallet au compte utilisateur déjà connecté
  Future<UserModel> linkWalletToAccount(BuildContext context) async {
    final result = await _web3Service.linkWalletToAccount(context);
    
    // Récupérer les données utilisateur mises à jour
    final user = UserModel.fromJson(result['user']);
    await _storageService.saveUserData(jsonEncode(user.toJson()));
    return user;
  }

  /// Délier le wallet du compte
  Future<void> unlinkWallet() async {
    await _web3Service.unlinkWallet();
    
    // Mettre à jour les données utilisateur locales
    final userData = await _storageService.getUserData();
    if (userData != null) {
      final user = UserModel.fromJson(jsonDecode(userData));
      // Créer un nouveau UserModel sans wallet
      final updatedUser = UserModel(
        id: user.id,
        email: user.email,
        firstName: user.firstName,
        lastName: user.lastName,
        role: user.role,
        bio: user.bio,
        walletAddress: null,
      );
      await _storageService.saveUserData(jsonEncode(updatedUser.toJson()));
    }
  }
}
