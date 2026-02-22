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
      // Add a timeout to prevent hanging on slow network/API
      await Future.any([
        _repository.isAuthenticated().then((isAuth) async {
          if (isAuth) {
            _user = await _repository.getCurrentUser(forceRefresh: true);
            _isAuthenticated = true;
          } else {
            _isAuthenticated = false;
          }
        }),
        Future.delayed(const Duration(seconds: 3)).then((_) {
          debugPrint("Auth check timed out, proceeding to entry screen");
        }),
      ]);
      _clearError();
    } catch (e) {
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

  // ========== WEB3 AUTHENTICATION ==========

  /// Se connecter avec un wallet Web3 (SIWE)
  Future<void> loginWithWallet(BuildContext context) async {
    _setLoading(true);
    try {
      _user = await _repository.loginWithWallet(context);
      _isAuthenticated = true;
      _clearError();
    } catch (e) {
      _setError('Erreur de connexion Web3: ${e.toString()}');
      _isAuthenticated = false;
    } finally {
      _setLoading(false);
    }
  }

  /// Déconnecter le wallet Web3
  Future<void> disconnectWallet() async {
    try {
      await _repository.disconnectWallet();
    } catch (e) {
      _setError('Erreur lors de la déconnexion du wallet: ${e.toString()}');
    }
  }

  /// Vérifier si un wallet est connecté
  bool get isWalletConnected => _repository.isWalletConnected;

  /// Obtenir l'adresse du wallet connecté
  String? get connectedWalletAddress => _repository.connectedWalletAddress;

  // ========== WALLET LINKING (FLOW A) ==========

  /// Lier un wallet au compte utilisateur déjà connecté
  Future<void> linkWalletToAccount(BuildContext context) async {
    _setLoading(true);
    try {
      _user = await _repository.linkWalletToAccount(context);
      _clearError();
    } catch (e) {
      _setError('Erreur lors de la liaison du wallet: ${e.toString()}');
    } finally {
      _setLoading(false);
    }
  }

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
