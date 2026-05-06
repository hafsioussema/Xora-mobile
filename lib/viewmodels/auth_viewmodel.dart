/// ViewModel pour la gestion de l'authentification
/// Pattern MVVM - Contient la logique métier

import 'package:flutter/material.dart';
import '../models/user_model.dart';
import '../repositories/auth_repository.dart';

class AuthViewModel extends ChangeNotifier {
  final AuthRepository _repository = AuthRepository();

  UserModel? _user;
  bool _isLoading = false;
  String? _error;
  bool _isAuthenticated = false;
  bool _isWalletLoading = false;

  // Getters
  UserModel? get user => _user;
  bool get isLoading => _isLoading;
  bool get isWalletLoading => _isWalletLoading;
  String? get error => _error;
  bool get isAuthenticated => _isAuthenticated;


  /// Initialiser le ViewModel
  Future<void> init() async {
    await checkAuthStatus();
  }

  /// Vérifier si l'utilisateur est toujours authentifié
  Future<void> checkAuthStatus() async {
    _setLoading(true);
    try {
      final isAuth = await _repository.isAuthenticated();
      debugPrint('💡 checkAuthStatus: isAuth=$isAuth');
      if (isAuth) {
        _user = await _repository.getCurrentUser(forceRefresh: true);
        debugPrint('💡 checkAuthStatus: getCurrentUser success, user=${_user?.email}');
        _isAuthenticated = true;
      } else {
        _isAuthenticated = false;
      }
      _clearError();
    } catch (e, stackTrace) {
      debugPrint('🚨 checkAuthStatus Error: $e');
      debugPrint('🚨 checkAuthStatus StackTrace: $stackTrace');
      _setError(e.toString());
      _isAuthenticated = false;
    } finally {
      _setLoading(false);
    }
  }

  /// S'enregistrer
  Future<void> register({
    required String email,
    required String password,
    required String firstName,
    required String lastName,
    String? bio,
    String? walletAddress,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.register(
        email: email,
        password: password,
        firstName: firstName,
        lastName: lastName,
        bio: bio,
        walletAddress: walletAddress,
      );
      _isAuthenticated = true;
      _clearError();
    } catch (e) {
      _setError('Erreur lors de l\'enregistrement: ${e.toString()}');
      _isAuthenticated = false;
    } finally {
      _setLoading(false);
    }
  }

  /// Se connecter
  Future<void> login({
    required String email,
    required String password,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.login(
        email: email,
        password: password,
      );
      _isAuthenticated = true;
      _clearError();
    } catch (e) {
      _setError('Email ou mot de passe incorrect');
      _isAuthenticated = false;
    } finally {
      _setLoading(false);
    }
  }

  /// Se déconnecter
  Future<void> logout() async {
    _setLoading(true);
    try {
      await _repository.logout();
      _user = null;
      _isAuthenticated = false;
      _clearError();
    } catch (e) {
      _setError('Erreur lors de la déconnexion: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  /// Mettre à jour le profil
  Future<void> updateProfile({
    String? firstName,
    String? lastName,
    String? bio,
    String? walletAddress,
  }) async {
    _setLoading(true);
    try {
      _user = await _repository.updateProfile(
        firstName: firstName,
        lastName: lastName,
        bio: bio,
        walletAddress: walletAddress,
      );
      _clearError();
    } catch (e) {
      _setError('Erreur lors de la mise à jour du profil: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // ========== WALLET ==========

  /// Délier le wallet du compte
  Future<void> unlinkWallet() async {
    _setLoading(true);
    try {
      await _repository.unlinkWallet();
      // Rafraîchir les données utilisateur
      _user = await _repository.getCurrentUser();
      _clearError();
    } catch (e) {
      _setError('Erreur lors de la déconnexion du wallet: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

  // ========== HELPERS ==========

  void _setLoading(bool value) {
    _isLoading = value;
    notifyListeners();
  }

  void _setError(String error) {
    _error = error;
    notifyListeners();
  }

  void _clearError() {
    _error = null;
    notifyListeners();
  }

  /// Effacer l'erreur manuellement
  void clearError() {
    _clearError();
  }
}
