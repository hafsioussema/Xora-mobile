/// Service de stockage local (SharedPreferences)
/// Gère la persistence des tokens et données utilisateur

import 'package:shared_preferences/shared_preferences.dart';

class LocalStorageService {
  static final LocalStorageService _instance = LocalStorageService._internal();
  late SharedPreferences _prefs;

  static const String _accessTokenKey = 'access_token';
  static const String _refreshTokenKey = 'refresh_token';
  static const String _userDataKey = 'user_data';

  factory LocalStorageService() {
    return _instance;
  }

  LocalStorageService._internal();

  /// Initialiser le service
  Future<void> init() async {
    _prefs = await SharedPreferences.getInstance();
  }

  // ========== TOKENS ==========

  /// Sauvegarder les tokens
  Future<void> saveTokens(String accessToken, String refreshToken) async {
    await Future.wait([
      _prefs.setString(_accessTokenKey, accessToken),
      _prefs.setString(_refreshTokenKey, refreshToken),
    ]);
  }

  /// Obtenir le token d'accès
  Future<String?> getAccessToken() async {
    return _prefs.getString(_accessTokenKey);
  }

  /// Obtenir le token de rafraîchissement
  Future<String?> getRefreshToken() async {
    return _prefs.getString(_refreshTokenKey);
  }

  /// Mettre à jour le token d'accès
  Future<void> updateAccessToken(String accessToken) async {
    await _prefs.setString(_accessTokenKey, accessToken);
  }

  /// Supprimer les tokens
  Future<void> clearTokens() async {
    await Future.wait([
      _prefs.remove(_accessTokenKey),
      _prefs.remove(_refreshTokenKey),
    ]);
  }

  // ========== DONNÉES UTILISATEUR ==========

  /// Sauvegarder les données utilisateur
  Future<void> saveUserData(String userData) async {
    await _prefs.setString(_userDataKey, userData);
  }

  /// Obtenir les données utilisateur
  Future<String?> getUserData() async {
    return _prefs.getString(_userDataKey);
  }

  /// Supprimer les données utilisateur
  Future<void> clearUserData() async {
    await _prefs.remove(_userDataKey);
  }

  /// Nettoyer tout (logout)
  Future<void> clearAll() async {
    await _prefs.clear();
  }

  /// Vérifier si l'utilisateur est authentifié
  Future<bool> isAuthenticated() async {
    final token = await getAccessToken();
    return token != null && token.isNotEmpty;
  }
}
