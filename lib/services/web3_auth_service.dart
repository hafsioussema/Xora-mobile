import 'dart:async';
import 'package:flutter/material.dart';
import 'package:flutter/foundation.dart';
import 'package:logger/logger.dart';
import 'package:reown_appkit/reown_appkit.dart';
import 'package:web3dart/web3dart.dart';
import '../models/web3_models.dart';
import '../models/auth_response_model.dart' as auth_model;
import 'api_service.dart';

/// Service d'authentification Web3
/// Uses reown_appkit (official successor of discontinued web3modal_flutter)
class Web3AuthService {
  static final Web3AuthService _instance = Web3AuthService._internal();

  ReownAppKitModal? _appKitModal;
  final ApiService _apiService = ApiService();
  final Logger _logger = Logger();

  bool _isInitialized = false;
  String? _connectedAddress;

  // Completer for waiting on wallet connection events
  Completer<bool>? _connectionCompleter;

  factory Web3AuthService() {
    return _instance;
  }

  Web3AuthService._internal();

  /// Initialize ReownAppKitModal
  Future<void> init(BuildContext context) async {
    if (_isInitialized && _appKitModal != null) {
      _logger.i('ReownAppKitModal already initialized');
      return;
    }

    if (kIsWeb) {
      _logger.w('ReownAppKitModal is not fully supported on Flutter Web');
      _isInitialized = true;
      return;
    }

    try {
      _logger.i('Initializing ReownAppKitModal...');
      _appKitModal = ReownAppKitModal(
        context: context,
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

      // Subscribe to events BEFORE init
      _appKitModal!.onModalConnect.subscribe(_onModalConnect);
      _appKitModal!.onModalDisconnect.subscribe(_onModalDisconnect);
      _appKitModal!.onModalError.subscribe(_onModalError);
      _logger.i('Event listeners registered');

      _logger.i('Calling ReownAppKitModal.init()...');
      await _appKitModal!.init();
      _isInitialized = true;
      _logger.i('ReownAppKitModal initialized successfully');

      // Check if already connected from a previous session
      if (_appKitModal!.isConnected && _appKitModal!.session != null) {
        _connectedAddress = _appKitModal!.session!.getAddress('eip155');
        _logger.i('Restored previous session: $_connectedAddress');
      }
    } catch (e, stackTrace) {
      _logger.e('Error initializing ReownAppKitModal: $e');
      _logger.e('Error type: ${e.runtimeType}');
      _logger.e('Stack trace: $stackTrace');
      _isInitialized = false;
      rethrow;
    }
  }

  /// Event callback when wallet connects via modal
  void _onModalConnect(ModalConnect event) {
    _connectedAddress = event.session.getAddress('eip155');
    _logger.i('Wallet connected via modal: $_connectedAddress');
    if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
      _connectionCompleter!.complete(true);
    }
  }

  /// Event callback when wallet disconnects
  void _onModalDisconnect(ModalDisconnect event) {
    _logger.i('Wallet disconnected: ${event.topic}');
    _connectedAddress = null;
    if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
      _connectionCompleter!.complete(false);
    }
  }

  /// Event callback on modal error
  void _onModalError(ModalError event) {
    _logger.e('Modal error: ${event.message}');
    if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
      _connectionCompleter!.complete(false);
    }
  }

  /// Helper method to ensure address is in valid EIP-55 checksummed format
  String _checksumAddress(String address) {
    try {
      // Trim and normalize input
      String cleanAddress = address.trim();
      if (cleanAddress.toLowerCase().startsWith('0x')) {
        cleanAddress = cleanAddress.substring(2);
      }
      
      // Ensure address is 40 hex characters
      if (cleanAddress.length != 40) {
        _logger.w('Invalid address length: ${cleanAddress.length}, expected 40');
        throw Exception('Address must be 40 hex characters');
      }
      
      // Use web3dart's EthereumAddress (Hedera EVM-compatible address) which handles EIP-55 checksum internally
      // The hex property returns the checksummed address
      final ethereumAddress = EthereumAddress.fromHex('0x$cleanAddress');
      
      // Get the checksummed representation
      // In web3dart v3, we can use the toString() method to get checksummed address
      final checksummedHex = ethereumAddress.toString();
      final result = '0x$checksummedHex';
      _logger.i('Checksummed address: $result');
      return result;
    } catch (e) {
      _logger.w('Failed to process address $address: $e');
      // Return original with 0x prefix if processing fails
      return address.startsWith('0x') || address.startsWith('0X') 
        ? address.toLowerCase()
        : '0x${address.toLowerCase()}';
    }
  }

  /// Open wallet connection modal
  Future<void> openModal() async {
    try {
      if (kIsWeb) {
        throw Exception('Web3 wallet connection is not supported on Flutter Web.');
      }
      if (!_isInitialized || _appKitModal == null) {
        throw Exception('ReownAppKitModal not initialized. Call init() first.');
      }

      _logger.i('Opening ReownAppKitModal...');
      _logger.i('  - isConnected: ${_appKitModal!.isConnected}');
      _logger.i('  - session: ${_appKitModal!.session}');

      await _appKitModal!.openModalView();
      _logger.i('openModalView() returned');
    } catch (e, stackTrace) {
      _logger.e('Error in openModal: $e');
      _logger.e('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Get the connected wallet address
  String? get connectedAddress {
    if (!_isInitialized || _appKitModal == null) return _connectedAddress;
    if (_appKitModal!.isConnected && _appKitModal!.session != null) {
      return _appKitModal!.session!.getAddress('eip155') ?? _connectedAddress;
    }
    return _connectedAddress;
  }

  /// Check if a wallet is connected
  bool get isConnected {
    if (!_isInitialized || _appKitModal == null) return false;
    return _appKitModal?.isConnected ?? false;
  }

  /// Full Web3 authentication flow (SIWE)
  Future<auth_model.AuthResponse> authenticateWithWallet(
      BuildContext context) async {
    try {
      if (kIsWeb) {
        throw Exception('Web3 authentication is not available on Flutter Web.');
      }

      // Initialize if not done yet
      if (!_isInitialized) {
        await init(context);
      }

      // 1. Connect wallet if not connected
      if (!isConnected) {
        _logger.i('Opening modal for wallet connection...');
        _connectionCompleter = Completer<bool>();

        try {
          // Await the modal view. In many versions, this returns when the modal is closed.
          await openModal();
          _logger.i('Modal closed, checking connection status...');
          
          // Small delay to allow events to process if needed
          await Future.delayed(const Duration(milliseconds: 500));
          
          if (!isConnected && _connectionCompleter != null && !_connectionCompleter!.isCompleted) {
            _logger.i('User closed modal without connecting. Cancelling.');
            _connectionCompleter!.complete(false);
          }
        } catch (e) {
          _logger.e('Error opening modal: $e');
          if (_connectionCompleter != null && !_connectionCompleter!.isCompleted) {
            _connectionCompleter!.complete(false);
          }
        }

        _logger.i('Waiting for wallet connection event (with timeout)...');
        final connected = await _connectionCompleter!.future
            .timeout(const Duration(seconds: 45), onTimeout: () {
          _logger.e('Wallet connection timeout after 45 seconds');
          return false;
        });
        _connectionCompleter = null;

        if (!connected) {
          throw Exception('Wallet connection failed or was cancelled');
        }
        _logger.i('Wallet connected successfully!');
      }

      final address = connectedAddress;
      if (address == null) {
        throw Exception('No wallet address found');
      }

      // Convert address to EIP-55 checksummed format
      final checksummedAddress = _checksumAddress(address);
      _logger.i('Authenticating with wallet: $checksummedAddress');

      // 2. Get nonce from backend
      final nonceResponse = await _apiService.getWeb3Nonce(checksummedAddress);
      _logger.i('Received nonce: ${nonceResponse.nonce}');

      // 3. Create SIWE message
      final siweMessage = SiweMessage.create(
        address: checksummedAddress,
        nonce: nonceResponse.nonce,
      );
      final message = siweMessage.toMessage();
      _logger.i('SIWE message created');

      // 4. Sign message with wallet
      final signature = await _signMessage(message, checksummedAddress);
      _logger.i('Message signed: ${signature.substring(0, 20)}...');

      // 5. Verify signature on backend
      final verifyRequest = Web3VerifyRequest(
        message: message,
        signature: signature,
      );

      final authResponse = await _apiService.verifyWeb3Signature(verifyRequest);
      _logger.i('Authentication successful!');

      return authResponse;
    } catch (e, stackTrace) {
      _logger.e('Web3 authentication error: $e');
      _logger.e('Error type: ${e.runtimeType}');
      _logger.e('Stack trace: $stackTrace');
      rethrow;
    }
  }

  /// Sign a message with the connected wallet
  Future<String> _signMessage(String message, String checksummedAddress) async {
    try {
      if (_appKitModal == null || _appKitModal!.session == null) {
        throw Exception('Wallet not connected');
      }

      final chainId = _appKitModal!.selectedChain?.chainId ?? 'eip155:295';
      _logger.i('Signing message on chain: $chainId');

      final signature = await _appKitModal!.request(
        topic: _appKitModal!.session!.topic,
        chainId: chainId,
        request: SessionRequestParams(
          method: 'personal_sign',
          params: [message, checksummedAddress],
        ),
      );

      return signature as String;
    } catch (e) {
      _logger.e('Error signing message: $e');
      throw Exception('Failed to sign message: $e');
    }
  }

  /// Disconnect the wallet
  Future<void> disconnect() async {
    if (_isInitialized && _appKitModal != null && isConnected) {
      await _appKitModal!.disconnect();
      _connectedAddress = null;
      _logger.i('Wallet disconnected');
    }
  }

  // ========== HBAR TRANSFER (Purchase PCT) ==========

  /// Send HBAR to treasury via WalletConnect (user approves in HashPack)
  /// Returns transaction hash on success, throws on failure/rejection
  Future<String> sendHbarTransfer({
    required String treasuryEvmAddress,
    required double amountHbar,
  }) async {
    if (_appKitModal == null || !isConnected || _appKitModal!.session == null) {
      throw Exception('Wallet not connected');
    }

    final fromAddress = connectedAddress;
    if (fromAddress == null) {
      throw Exception('No wallet address found');
    }

    // Convert HBAR to wei (1 HBAR = 10^18 tinybar on Hedera EVM)
    final weiAmount = BigInt.from(amountHbar * 1e18);
    final hexValue = '0x${weiAmount.toRadixString(16)}';

    final chainId = _appKitModal!.selectedChain?.chainId ?? 'eip155:296';
    _logger.i('Sending $amountHbar HBAR ($hexValue wei) from $fromAddress to $treasuryEvmAddress on chain $chainId');

    try {
      final txHash = await _appKitModal!.request(
        topic: _appKitModal!.session!.topic,
        chainId: chainId,
        request: SessionRequestParams(
          method: 'eth_sendTransaction',
          params: [
            {
              'from': fromAddress,
              'to': treasuryEvmAddress,
              'value': hexValue,
              'data': '0x',
            }
          ],
        ),
      );

      _logger.i('Transaction hash: $txHash');
      return txHash as String;
    } catch (e) {
      _logger.e('HBAR transfer error: $e');
      if (e.toString().contains('rejected') || e.toString().contains('cancelled') || e.toString().contains('denied')) {
        throw Exception('Transaction rejected in wallet');
      }
      rethrow;
    }
  }

  // ========== WALLET LINKING (FLOW A) ==========

  /// Link a wallet to an existing user account (already authenticated)
  Future<Map<String, dynamic>> linkWalletToAccount(BuildContext context) async {
    try {
      if (kIsWeb) {
        throw Exception(
            'Web3 wallet connection is not available on Flutter Web. Please use a native mobile or desktop app.');
      }

      // Initialize if not done yet
      if (!_isInitialized) {
        await init(context);
      }

      // 1. Connect wallet if not already connected
      if (!isConnected) {
        _logger.i('Opening AppKit modal for wallet linking...');

        // Create a Completer for the connection result
        _connectionCompleter = Completer<bool>();

        // Open modal and wait for it to be shown
        try {
          await openModal();
          _logger.i('AppKit modal opened for wallet linking');
        } catch (e) {
          _logger.e('Modal error (link): $e');
          _connectionCompleter = null;
          throw Exception('Could not open wallet modal. Please try again.');
        }

        // Poll: detect connection OR modal dismissed (every 500ms, max 30s)
        // This resolves the completer early if the user closes the modal
        Timer? pollTimer;
        int pollCount = 0;
        pollTimer = Timer.periodic(const Duration(milliseconds: 500), (timer) {
          pollCount++;
          if (_connectionCompleter == null || _connectionCompleter!.isCompleted) {
            timer.cancel();
            return;
          }
          // Log every 5 seconds for debugging
          if (pollCount % 10 == 0) {
            _logger.i('Poll check #$pollCount — isOpen: ${_appKitModal?.isOpen}, isConnected: $isConnected');
          }
          // If connected, the _onModalConnect callback already completes it
          // If modal was closed without connecting, detect via isOpen
          if (_appKitModal != null && !_appKitModal!.isOpen && !isConnected) {
            _logger.i('Modal dismissed without connection (poll #$pollCount)');
            if (!_connectionCompleter!.isCompleted) {
              _connectionCompleter!.complete(false);
            }
            timer.cancel();
          }
        });

        final connected = await _connectionCompleter!.future
            .timeout(const Duration(seconds: 30), onTimeout: () {
          _logger.e('Wallet link connection timeout after 30s — isOpen: ${_appKitModal?.isOpen}');
          return false;
        });

        pollTimer.cancel();
        _connectionCompleter = null;

        if (!connected || !isConnected) {
          throw Exception(
            'Wallet not connected. Make sure you have a wallet app (e.g. HashPack) '
            'installed on a real device — wallet linking does not work on the iOS Simulator.',
          );
        }
      }

      final address = connectedAddress;
      if (address == null) {
        throw Exception('No wallet address found');
      }

      // Convert address to EIP-55 checksummed format
      final checksummedAddress = _checksumAddress(address);
      _logger.i('Linking wallet: $checksummedAddress');

      // 2. Get nonce from backend (authenticated endpoint)
      final nonceResponse = await _apiService.getWalletLinkNonce(checksummedAddress);
      _logger.i('Received link nonce: ${nonceResponse.nonce}');

      // 3. Create SIWE message for linking
      final siweMessage = SiweMessage.create(
        address: checksummedAddress,
        nonce: nonceResponse.nonce,
      );
      final message = siweMessage.toMessage();
      _logger.i('SIWE link message created');

      // 4. Sign message with wallet
      final signature = await _signMessage(message, checksummedAddress);
      _logger.i('Message signed: ${signature.substring(0, 20)}...');

      // 5. Send signature to backend for linking
      final verifyRequest = Web3VerifyRequest(
        message: message,
        signature: signature,
      );

      final result = await _apiService.verifyWalletLink(verifyRequest);
      _logger.i('Wallet linked successfully!');

      return result;
    } catch (e) {
      _logger.e('Wallet linking error: $e');
      rethrow;
    }
  }

  /// Unlink wallet from user account
  Future<Map<String, dynamic>> unlinkWallet() async {
    try {
      final result = await _apiService.unlinkWallet();
      _logger.i('Wallet unlinked successfully');

      // Also disconnect the WalletConnect session
      await disconnect();

      return result;
    } catch (e) {
      _logger.e('Wallet unlinking error: $e');
      rethrow;
    }
  }

  /// Get the AppKit modal instance
  ReownAppKitModal? get appKitModal => _appKitModal;

  /// Cleanup
  void dispose() {
    if (_isInitialized && _appKitModal != null) {
      _appKitModal!.onModalConnect.unsubscribe(_onModalConnect);
      _appKitModal!.onModalDisconnect.unsubscribe(_onModalDisconnect);
      _appKitModal!.onModalError.unsubscribe(_onModalError);
      _appKitModal!.dispose();
    }
  }
}
