import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:flutter/services.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:promptchain_mobile/theme/app_theme.dart';
import 'package:promptchain_mobile/services/wallet_webview_service.dart';

/// Full-screen WebView screen for wallet connection via HashConnect
class WalletWebViewScreen extends StatefulWidget {
  final VoidCallback? onWalletConnected;
  final VoidCallback? onCancelled;

  const WalletWebViewScreen({
    super.key,
    this.onWalletConnected,
    this.onCancelled,
  });

  @override
  State<WalletWebViewScreen> createState() => _WalletWebViewScreenState();
}

class _WalletWebViewScreenState extends State<WalletWebViewScreen> {
  late WebViewController _controller;
  final WalletWebViewService _walletService = WalletWebViewService();
  bool _isLoading = true;
  String? _errorMessage;
  bool _isProcessingAuth = false;

  @override
  void initState() {
    super.initState();
    _setupWebView();
  }

  void _setupWebView() {
    _controller = WebViewController()
      ..setJavaScriptMode(JavaScriptMode.unrestricted)
      ..setBackgroundColor(const Color(0xFF0a0a1a))
      ..setNavigationDelegate(
        NavigationDelegate(
          onPageStarted: (_) {
            if (mounted) setState(() => _isLoading = true);
          },
          onPageFinished: (_) {
            if (mounted) setState(() => _isLoading = false);
          },
          onWebResourceError: (error) {
            if (!mounted) return;
            setState(() {
              _isLoading = false;
              _errorMessage = 'Failed to load: ${error.description}';
            });
          },
          onNavigationRequest: (request) async {
            final url = request.url;
            if (url.startsWith('http://') || url.startsWith('https://')) {
              return NavigationDecision.navigate;
            }
            // Allow hashpack:// and other wallet deep links to be handled externally
            if (url.startsWith('hashpack://') || url.startsWith('hedera://')) {
              try {
                await launchUrl(Uri.parse(url), mode: LaunchMode.externalApplication);
              } catch (e) {
                debugPrint('Could not launch deep link $url: $e');
              }
              return NavigationDecision.prevent;
            }
            return NavigationDecision.prevent;
          },
        ),
      )
      ..addJavaScriptChannel(
        'FlutterChannel',
        onMessageReceived: _handleJavaScriptMessage,
      )
      ..loadFlutterAsset('assets/web/wallet_connect.html');
  }

  Future<void> _handleJavaScriptMessage(JavaScriptMessage message) async {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final type = data['type'] as String?;

      switch (type) {
        case 'wallet_connected':
          final accountId = data['accountId'] as String?;
          final network = data['network'] as String? ?? 'testnet';

          if (accountId != null) {
            if (_isProcessingAuth) return;
            if (mounted) setState(() => _isProcessingAuth = true);

            await _walletService.handleWebViewMessage(message.message);

            // Link wallet to account via API
            try {
              await _walletService.linkWalletToAccount();
              if (mounted) {
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Wallet linked: $accountId'),
                    backgroundColor: AppTheme.successColor,
                  ),
                );
                widget.onWalletConnected?.call();
                Navigator.of(context).pop(true);
              }
            } catch (e) {
              if (mounted) {
                setState(() => _isProcessingAuth = false);
                ScaffoldMessenger.of(context).showSnackBar(
                  SnackBar(
                    content: Text('Failed to link wallet: ${e.toString().replaceAll('Exception: ', '')}'),
                    backgroundColor: AppTheme.errorColor,
                    duration: const Duration(seconds: 4),
                  ),
                );
              }
            }
          }
          break;

        case 'error':
          final msg = data['message'] as String?;
          if (mounted) setState(() => _errorMessage = msg);
          break;

        case 'close':
          widget.onCancelled?.call();
          if (mounted) Navigator.of(context).pop(false);
          break;
      }
    } catch (e) {
      debugPrint('Error handling JS message: $e');
    }
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0a1a),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0a0a1a),
        elevation: 0,
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () {
            widget.onCancelled?.call();
            Navigator.of(context).pop(false);
          },
        ),
        title: RichText(
          text: TextSpan(
            style: GoogleFonts.spaceGrotesk(
              fontSize: 18,
              fontWeight: FontWeight.bold,
            ),
            children: const [
              TextSpan(text: 'Connect ', style: TextStyle(color: Colors.white)),
              TextSpan(text: 'Wallet', style: TextStyle(color: AppTheme.neonCyan)),
            ],
          ),
        ),
        actions: [
          if (_isLoading)
            const Padding(
              padding: EdgeInsets.only(right: 16),
              child: Center(
                child: SizedBox(
                  width: 20,
                  height: 20,
                  child: CircularProgressIndicator(
                    color: AppTheme.neonCyan,
                    strokeWidth: 2,
                  ),
                ),
              ),
            ),
        ],
      ),
      body: Stack(
        children: [
          if (_errorMessage != null)
            Center(
              child: Padding(
                padding: const EdgeInsets.all(32),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const Icon(Icons.error_outline, color: AppTheme.errorColor, size: 48),
                    const SizedBox(height: 16),
                    Text(
                      _errorMessage!,
                      textAlign: TextAlign.center,
                      style: GoogleFonts.inter(color: AppTheme.textSecondary, fontSize: 14),
                    ),
                    const SizedBox(height: 24),
                    ElevatedButton(
                      onPressed: () {
                        setState(() => _errorMessage = null);
                        _controller.reload();
                      },
                      style: ElevatedButton.styleFrom(
                        backgroundColor: AppTheme.neonCyan,
                        foregroundColor: Colors.black,
                      ),
                      child: const Text('Retry'),
                    ),
                  ],
                ),
              ),
            )
          else
            WebViewWidget(controller: _controller),
        ],
      ),
    );
  }
}
