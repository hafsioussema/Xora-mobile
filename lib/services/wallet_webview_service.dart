import 'dart:convert';
import 'dart:async';
import 'package:flutter/material.dart';
import 'package:logger/logger.dart';
import 'api_service.dart';
import 'local_storage_service.dart';

/// Service that handles wallet connection via WebView (HashConnect)
/// Instead of using ReownAppKitModal (WalletConnect), this loads
/// the HashConnect JS SDK in a WebView and communicates back to Flutter.
class WalletWebViewService {
  static final WalletWebViewService _instance = WalletWebViewService._internal();
  factory WalletWebViewService() => _instance;
  WalletWebViewService._internal();

  final Logger _logger = Logger();
  final ApiService _apiService = ApiService();

  String? _connectedAccountId;
  String? _connectedNetwork;
  bool _isConnected = false;

  String? get connectedAccountId => _connectedAccountId;
  String? get connectedNetwork => _connectedNetwork;
  bool get isConnected => _isConnected;

  /// Handle JavaScript channel messages from the WebView
  Future<void> handleWebViewMessage(String message) async {
    try {
      final data = jsonDecode(message) as Map<String, dynamic>;
      final type = data['type'] as String?;

      switch (type) {
        case 'wallet_connected':
          _connectedAccountId = data['accountId'] as String?;
          _connectedNetwork = data['network'] as String? ?? 'testnet';
          _isConnected = true;
          _logger.i('Wallet connected via WebView: $_connectedAccountId on $_connectedNetwork');
          break;

        case 'error':
          _logger.e('WebView wallet error: ${data['message']}');
          break;

        case 'close':
          _logger.i('WebView wallet closed by user');
          break;

        default:
          _logger.w('Unknown WebView message type: $type');
      }
    } catch (e) {
      _logger.e('Error parsing WebView message: $e');
    }
  }

  /// Link the connected Hedera wallet to the authenticated user account
  Future<Map<String, dynamic>> linkWalletToAccount() async {
    if (!_isConnected || _connectedAccountId == null) {
      throw Exception('No wallet connected. Please connect your wallet first.');
    }

    _logger.i('Linking Hedera wallet $_connectedAccountId to account...');

    try {
      final result = await _apiService.linkHederaWallet(_connectedAccountId!);
      _logger.i('Wallet linked successfully: $result');
      return result;
    } catch (e) {
      _logger.e('Failed to link wallet: $e');
      rethrow;
    }
  }

  /// Disconnect the wallet
  void disconnect() {
    _connectedAccountId = null;
    _connectedNetwork = null;
    _isConnected = false;
    _logger.i('Wallet disconnected (WebView)');
  }
}
