import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:web3modal_flutter/web3modal_flutter.dart';
import '../models/web3_models.dart';
import '../models/auth_response_model.dart' as auth_model;
import 'api_service.dart';

/// Service d'authentification Web3
/// Gère la connexion aux wallets et le flux SIWE (Sign-In with Ethereum)
class Web3AuthService {
  static final Web3AuthService _instance = Web3AuthService._internal();

  W3MService? _w3mService;
  final ApiService _apiService = ApiService();
  final Logger _logger = Logger();

  bool _isInitialized = false;
  String? _connectedAddress;

  factory Web3AuthService() {
    return _instance;
  }

  Web3AuthService._internal();

  /// Initialiser le service Web3Modal
  Future<void> init() async {
    if (_isInitialized) return;

    // Web3Modal n'est pas supporté sur le web pour Flutter
    if (kIsWeb) {
      _logger.w('Web3Modal is not fully supported on Flutter Web');
      _isInitialized = true;
      return;
    }

    try {
      _w3mService = W3MService(
        projectId: '748c69be564404cb925205b7ec8ad85c',
        metadata: const PairingMetadata(
          name: 'PromptChain',
          description: 'AI Platform with Blockchain Integration',
          url: 'https://promptchain.app',
          icons: ['https://promptchain.app/logo.png'],
          redirect: Redirect(
            native: 'promptchain://',
            universal: 'https://promptchain.app',
          ),
        ),
      );

      await _w3mService!.init();
      _isInitialized = true;
      _logger.i('Web3Modal initialized successfully');

      // Écouter les changements de connexion
      _w3mService!.addListener(_onConnectionChanged);
    } catch (e) {
      _logger.e('Error initializing Web3Modal: $e');
      _isInitialized = true; // Marquer comme initialisé même en cas d'erreur
      rethrow;
    }
  }

  /// Callback lors du changement de connexion
  void _onConnectionChanged() {
    if (_w3mService?.isConnected ?? false) {
      _connectedAddress = _w3mService?.session?.address;
      _logger.i('Wallet connected: $_connectedAddress');
    } else {
      _connectedAddress = null;
      _logger.i('Wallet disconnected');
    }
  }

  /// Ouvrir le modal de connexion au wallet
  Future<void> openModal(BuildContext context) async {
    // Web3 n'est pas supporté sur le web
    if (kIsWeb) {
      throw Exception(
          'Web3 wallet connection is not supported on Flutter Web. Please use a mobile app or desktop application.');
    }

    if (!_isInitialized) {
      await init();
    }
    await _w3mService!.openModal(context);
  }

  /// Obtenir l'adresse du wallet connecté
  String? get connectedAddress {
    if (!_isInitialized || _w3mService == null) return _connectedAddress;
    return _connectedAddress ?? _w3mService?.session?.address;
  }

  /// Vérifier si un wallet est connecté
  bool get isConnected {
    if (!_isInitialized || _w3mService == null) return false;
    return _w3mService?.isConnected ?? false;
  }

  /// Flux complet d'authentification Web3 (SIWE)
  /// 1. Connecter le wallet (si pas déjà connecté)
  /// 2. Créer et signer un message SIWE
  /// 3. Envoyer la signature au backend pour vérification
  /// 4. Retourner les tokens JWT
  Future<auth_model.AuthResponse> authenticateWithWallet(
      BuildContext context) async {
    try {
      // Web3 n'est pas supporté sur le web
      if (kIsWeb) {
        throw Exception(
            'Web3 authentication is not available on Flutter Web. Please use a native mobile or desktop app.');
      }

      // Initialisation si pas déjà fait
      if (!_isInitialized) {
        await init();
      }

      // 1. Vérifier/Connecter le wallet
      if (!isConnected) {
        await openModal(context);

        // Attendre que la connexion soit établie
        int attempts = 0;
        while (!isConnected && attempts < 30) {
          await Future.delayed(const Duration(milliseconds: 500));
          attempts++;
        }

        if (!isConnected) {
          throw Exception('Wallet connection timeout');
        }
      }

      final address = connectedAddress;
      if (address == null) {
        throw Exception('No wallet address found');
      }

      _logger.i('Authenticating with wallet: $address');

      // 2. Obtenir un nonce du backend
      final nonceResponse = await _apiService.getWeb3Nonce(address);
      _logger.i('Received nonce: ${nonceResponse.nonce}');

      // 3. Créer le message SIWE
      final siweMessage = SiweMessage.create(
        address: address,
        nonce: nonceResponse.nonce,
      );
      final message = siweMessage.toMessage();
      _logger.i('SIWE message created:\n$message');

      // 4. Signer le message avec le wallet
      final signature = await _signMessage(message);
      _logger.i('Message signed: ${signature.substring(0, 20)}...');

      // 5. Vérifier la signature sur le backend
      final verifyRequest = Web3VerifyRequest(
        message: message,
        signature: signature,
      );

      final authResponse = await _apiService.verifyWeb3Signature(verifyRequest);
      _logger.i('Authentication successful!');

      return authResponse;
    } catch (e) {
      _logger.e('Web3 authentication error: $e');
      rethrow;
    }
  }

  /// Signer un message avec le wallet connecté
  Future<String> _signMessage(String message) async {
    try {
      if (_w3mService == null || _w3mService?.session == null) {
        throw Exception('Wallet not connected');
      }

      final signature = await _w3mService!.request(
        topic: _w3mService!.session!.topic,
        chainId: 'eip155:1', // Ethereum Mainnet
        request: SessionRequestParams(
          method: 'personal_sign',
          params: [message, connectedAddress],
        ),
      );

      return signature as String;
    } catch (e) {
      _logger.e('Error signing message: $e');
      throw Exception('Failed to sign message: $e');
    }
  }

  /// Déconnecter le wallet
  Future<void> disconnect() async {
    if (_isInitialized && _w3mService != null && isConnected) {
      await _w3mService!.disconnect();
      _connectedAddress = null;
      _logger.i('Wallet disconnected');
    }
  }

  /// Obtenir le service W3M
  W3MService? get w3mService => _w3mService;

  /// Cleanup
  void dispose() {
    if (_isInitialized && _w3mService != null) {
      _w3mService?.removeListener(_onConnectionChanged);
    }
  }
}
