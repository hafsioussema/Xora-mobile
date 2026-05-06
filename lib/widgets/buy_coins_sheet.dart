/// Buy Coins Modal — Bottom Sheet
/// Allows user to purchase PCTT tokens with HBAR via wallet approval
/// Flow:
///   1. User selects HBAR amount
///   2. Opens wallet WebView in "purchase mode" to sign HBAR transfer
///   3. HashConnect sends transaction to HashPack for approval
///   4. On success, backend verifies on-chain and credits PCTT

import 'dart:convert';
import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import 'package:webview_flutter/webview_flutter.dart';
import 'package:url_launcher/url_launcher.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../viewmodels/auth_viewmodel.dart';

class BuyCoinsSheet extends StatefulWidget {
  final int currentBalance;
  final void Function(int amount)? onPurchaseComplete;

  const BuyCoinsSheet({
    Key? key,
    required this.currentBalance,
    this.onPurchaseComplete,
  }) : super(key: key);

  /// Show the bottom sheet
  static Future<void> show(
    BuildContext context, {
    required int currentBalance,
    void Function(int amount)? onPurchaseComplete,
  }) {
    return showModalBottomSheet(
      context: context,
      isScrollControlled: true,
      backgroundColor: Colors.transparent,
      builder: (_) => ChangeNotifierProvider.value(
        value: Provider.of<AuthViewModel>(context, listen: false),
        child: BuyCoinsSheet(
          currentBalance: currentBalance,
          onPurchaseComplete: onPurchaseComplete,
        ),
      ),
    );
  }

  @override
  State<BuyCoinsSheet> createState() => _BuyCoinsSheetState();
}

class _BuyCoinsSheetState extends State<BuyCoinsSheet> {
  final _api = ApiService();
  final _amountController = TextEditingController(text: '1');
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _result;
  String? _statusMessage;

  static const int _exchangeRate = 100; // 1 HBAR = 100 PCTT
  static const List<int> _quickAmounts = [1, 5, 10, 50, 100];

  int get _hbarAmount => int.tryParse(_amountController.text) ?? 0;
  int get _pctPreview => _hbarAmount * _exchangeRate;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  /// Purchase flow: close bottom sheet, open WebView for full purchase
  Future<void> _purchase() async {
    if (_hbarAmount <= 0) return;

    // Capture references before any async gaps
    final authVM = context.read<AuthViewModel>();
    final walletAddress = authVM.user?.walletAddress;
    final navigator = Navigator.of(context);
    final scaffoldMessenger = ScaffoldMessenger.of(context);
    final onComplete = widget.onPurchaseComplete;
    final hbar = _hbarAmount;
    final pctt = _pctPreview;

    if (walletAddress == null || walletAddress.isEmpty) {
      setState(() => _error = 'Please link your wallet first from the dashboard');
      return;
    }

    // Close the bottom sheet first, then open the WebView
    // This avoids the "deactivated widget ancestor" error
    navigator.pop();

    // Open the full purchase WebView screen
    final purchaseResult = await navigator.push<Map<String, dynamic>>(
      MaterialPageRoute(
        builder: (context) => _PurchaseWebViewScreen(
          amountHbar: hbar,
          treasuryAccountId: null, // Will be fetched inside
          pcttAmount: pctt,
        ),
      ),
    );

    if (purchaseResult != null && purchaseResult['success'] == true) {
      // Refresh user data to update balance
      await authVM.checkAuthStatus();
      final creditedAmount = purchaseResult['pctAmount'] ?? pctt;
      onComplete?.call(creditedAmount);
      scaffoldMessenger.showSnackBar(
        SnackBar(
          content: Text('✓ $creditedAmount PCTT credited to your account!'),
          backgroundColor: AppTheme.successColor,
          duration: const Duration(seconds: 4),
        ),
      );
    }
  }

  @override
  Widget build(BuildContext context) {
    final authVM = context.watch<AuthViewModel>();
    final walletLinked = authVM.user?.walletAddress != null &&
        authVM.user!.walletAddress!.isNotEmpty;

    return Container(
      decoration: BoxDecoration(
        color: AppTheme.bgPrimary,
        borderRadius: const BorderRadius.vertical(top: Radius.circular(24)),
        border: Border.all(
          color: AppTheme.neonGreen.withOpacity(0.15),
          width: 1,
        ),
      ),
      child: Padding(
        padding: EdgeInsets.fromLTRB(
          24, 16, 24,
          MediaQuery.of(context).viewInsets.bottom + 24,
        ),
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
            // Drag handle
            Center(
              child: Container(
                width: 40,
                height: 4,
                decoration: BoxDecoration(
                  color: AppTheme.glassBorder,
                  borderRadius: BorderRadius.circular(2),
                ),
              ),
            ),
            const SizedBox(height: 20),

            // Title
            Row(
              children: [
                Icon(Icons.monetization_on, color: AppTheme.neonGreen, size: 24),
                const SizedBox(width: 10),
                Text(
                  'Buy PCTT Tokens',
                  style: GoogleFonts.spaceGrotesk(
                    color: AppTheme.textPrimary,
                    fontSize: 20,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Text(
              'Exchange Rate: 1 HBAR = $_exchangeRate PCTT',
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.neonGreen.withOpacity(0.7),
                fontSize: 12,
              ),
            ),
            const SizedBox(height: 20),

            // Wallet & Balance info
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: AppTheme.cardSurface,
                borderRadius: BorderRadius.circular(12),
                border: Border.all(color: AppTheme.glassBorder),
              ),
              child: Column(
                children: [
                  Row(
                    children: [
                      Icon(
                        walletLinked ? Icons.check_circle : Icons.warning_amber,
                        color: walletLinked ? AppTheme.neonCyan : AppTheme.neonMagenta,
                        size: 16,
                      ),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          walletLinked
                              ? 'Wallet: ${_shortenAddress(authVM.user!.walletAddress!)}'
                              : 'No wallet linked',
                          style: GoogleFonts.jetBrainsMono(
                            color: walletLinked ? AppTheme.neonCyan : AppTheme.neonMagenta,
                            fontSize: 11,
                          ),
                        ),
                      ),
                    ],
                  ),
                  const SizedBox(height: 8),
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'PCTT Balance',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      Text(
                        '${widget.currentBalance} PCTT',
                        style: GoogleFonts.jetBrainsMono(
                          color: AppTheme.neonGreen,
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
                    ],
                  ),
                ],
              ),
            ),
            const SizedBox(height: 20),

            // Amount input
            Text(
              'Amount (HBAR)',
              style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
            ),
            const SizedBox(height: 8),
            TextField(
              controller: _amountController,
              keyboardType: TextInputType.number,
              onChanged: (_) => setState(() {}),
              style: GoogleFonts.jetBrainsMono(
                color: AppTheme.textPrimary,
                fontSize: 18,
              ),
              decoration: InputDecoration(
                prefixIcon: Icon(Icons.currency_exchange, color: AppTheme.neonCyan),
                suffixText: 'HBAR',
                suffixStyle: GoogleFonts.jetBrainsMono(
                  color: AppTheme.textTertiary,
                  fontSize: 14,
                ),
              ),
            ),
            const SizedBox(height: 12),

            // Quick amounts
            Wrap(
              spacing: 8,
              children: _quickAmounts.map((amount) => GestureDetector(
                onTap: () {
                  _amountController.text = amount.toString();
                  setState(() {});
                },
                child: Container(
                  padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 8),
                  decoration: BoxDecoration(
                    color: _hbarAmount == amount
                        ? AppTheme.neonGreen.withOpacity(0.12)
                        : AppTheme.cardSurface,
                    borderRadius: BorderRadius.circular(20),
                    border: Border.all(
                      color: _hbarAmount == amount
                          ? AppTheme.neonGreen.withOpacity(0.4)
                          : AppTheme.glassBorder,
                    ),
                  ),
                  child: Text(
                    '$amount HBAR',
                    style: GoogleFonts.jetBrainsMono(
                      color: _hbarAmount == amount
                          ? AppTheme.neonGreen
                          : AppTheme.textSecondary,
                      fontSize: 12,
                      fontWeight: FontWeight.bold,
                    ),
                  ),
                ),
              )).toList(),
            ),
            const SizedBox(height: 16),

            // Preview
            if (_hbarAmount > 0)
              Container(
                padding: const EdgeInsets.all(12),
                decoration: BoxDecoration(
                  color: AppTheme.neonGreen.withOpacity(0.05),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.neonGreen.withOpacity(0.15)),
                ),
                child: Column(
                  children: [
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('You pay', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                        Text(
                          '$_hbarAmount HBAR',
                          style: GoogleFonts.jetBrainsMono(
                            color: AppTheme.neonCyan,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    Padding(
                      padding: const EdgeInsets.symmetric(vertical: 4),
                      child: Icon(Icons.arrow_downward, color: AppTheme.neonGreen.withOpacity(0.5), size: 16),
                    ),
                    Row(
                      mainAxisAlignment: MainAxisAlignment.spaceBetween,
                      children: [
                        Text('You receive', style: TextStyle(color: AppTheme.textSecondary, fontSize: 13)),
                        Text(
                          '$_pctPreview PCTT',
                          style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.neonGreen,
                            fontSize: 20,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                  ],
                ),
              ),
            const SizedBox(height: 16),

            // Error
            if (_error != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.neonMagenta.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.neonMagenta.withOpacity(0.3)),
                ),
                child: Row(
                  children: [
                    Icon(Icons.error_outline, color: AppTheme.neonMagenta, size: 18),
                    const SizedBox(width: 8),
                    Expanded(
                      child: Text(
                        _error!,
                        style: TextStyle(color: AppTheme.neonMagenta, fontSize: 12),
                      ),
                    ),
                  ],
                ),
              ),

            // Purchase button
            SizedBox(
              width: double.infinity,
              height: 50,
              child: ElevatedButton(
                onPressed: (_isLoading || _hbarAmount <= 0 || !walletLinked) ? null : _purchase,
                style: ElevatedButton.styleFrom(
                  backgroundColor: AppTheme.neonGreen,
                  foregroundColor: AppTheme.bgPrimary,
                  disabledBackgroundColor: AppTheme.neonGreen.withOpacity(0.2),
                  shape: RoundedRectangleBorder(
                    borderRadius: BorderRadius.circular(12),
                  ),
                ),
                child: !walletLinked
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          Icon(Icons.wallet, size: 18),
                          const SizedBox(width: 8),
                          Text(
                            'Link wallet first',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 16,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      )
                    : Text(
                        'Buy ${_pctPreview > 0 ? "$_pctPreview PCTT" : "Tokens"}',
                        style: GoogleFonts.spaceGrotesk(
                          fontSize: 16,
                          fontWeight: FontWeight.bold,
                        ),
                      ),
              ),
            ),
            const SizedBox(height: 8),
            Center(
              child: Text(
                'Opens wallet connection to sign the transaction.',
                style: GoogleFonts.inter(
                  color: AppTheme.textTertiary,
                  fontSize: 10,
                ),
                textAlign: TextAlign.center,
              ),
            ),
          ],
          ),
        ),
      ),
    );
  }

  String _shortenAddress(String address) {
    if (address.length <= 12) return address;
    return '${address.substring(0, 6)}...${address.substring(address.length - 4)}';
  }
}


/// Full-screen WebView screen that handles the entire purchase flow:
/// 1. Connects wallet via HashConnect
/// 2. Signs the HBAR transfer transaction
/// 3. Confirms the purchase with the backend
/// 4. Returns the result
class _PurchaseWebViewScreen extends StatefulWidget {
  final int amountHbar;
  final String? treasuryAccountId;
  final int pcttAmount;

  const _PurchaseWebViewScreen({
    required this.amountHbar,
    this.treasuryAccountId,
    required this.pcttAmount,
  });

  @override
  State<_PurchaseWebViewScreen> createState() => _PurchaseWebViewScreenState();
}

class _PurchaseWebViewScreenState extends State<_PurchaseWebViewScreen> {
  late WebViewController _controller;
  final _api = ApiService();
  bool _isLoading = true;
  bool _walletConnected = false;
  bool _purchaseSetup = false;
  bool _isConfirming = false;
  String? _treasuryId;
  String _statusText = 'Connecting wallet...';

  @override
  void initState() {
    super.initState();
    _initPurchase();
  }

  Future<void> _initPurchase() async {
    // Fetch treasury ID before setting up the WebView
    try {
      _treasuryId = widget.treasuryAccountId ?? await _api.getTreasuryAccountId();
      if (_treasuryId == null) {
        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Treasury not available. Please try again later.'),
              backgroundColor: AppTheme.errorColor,
            ),
          );
          Navigator.of(context).pop(null);
        }
        return;
      }
    } catch (e) {
      if (mounted) Navigator.of(context).pop(null);
      return;
    }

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
          onNavigationRequest: (request) async {
            final url = request.url;
            if (url.startsWith('http://') || url.startsWith('https://')) {
              return NavigationDecision.navigate;
            }
            if (url.startsWith('hashpack://') || url.startsWith('hedera://')) {
              try {
                // ignore: deprecated_member_use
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

    if (mounted) setState(() {});
  }

  Future<void> _handleJavaScriptMessage(JavaScriptMessage message) async {
    try {
      final data = jsonDecode(message.message) as Map<String, dynamic>;
      final type = data['type'] as String?;

      switch (type) {
        case 'wallet_connected':
          if (!_walletConnected && mounted) {
            setState(() {
              _walletConnected = true;
              _statusText = 'Wallet connected! Setting up purchase...';
            });
            // Inject purchase setup now that wallet is connected
            _injectPurchaseSetup();
          }
          break;

        case 'transaction_success':
          // HBAR transfer signed — now confirm with backend
          if (mounted) {
            setState(() {
              _isConfirming = true;
              _statusText = 'Verifying transaction on-chain...';
            });
          }
          await _confirmPurchase(data);
          break;

        case 'transaction_error':
          if (mounted) {
            setState(() => _statusText = 'Transaction failed: ${data['error']}');
            ScaffoldMessenger.of(context).showSnackBar(
              SnackBar(
                content: Text('Transaction failed: ${data['error'] ?? 'Unknown error'}'),
                backgroundColor: AppTheme.errorColor,
              ),
            );
          }
          break;

        case 'close':
          if (mounted) Navigator.of(context).pop(null);
          break;
      }
    } catch (e) {
      debugPrint('Error handling JS message in purchase WebView: $e');
    }
  }

  /// Confirm the purchase with the backend after HBAR transfer is signed
  Future<void> _confirmPurchase(Map<String, dynamic> txData) async {
    try {
      final confirmResult = await _api.confirmBuy(
        hbarTxId: txData['txId'] as String,
        amountHbar: (txData['amountHbar'] as num).toDouble(),
        userAccountId: txData['userAccountId'] as String,
      );

      if (!mounted) return;

      if (confirmResult['success'] == true) {
        // Remove WebView from widget tree to prevent SurfaceView buffer crash on pop
        setState(() {
          _controller = WebViewController(); // replace with empty
        });
        await Future.delayed(const Duration(milliseconds: 100));
        
        Navigator.of(context).pop({
          'success': true,
          'pctAmount': confirmResult['outputAmount'] ?? widget.pcttAmount,
          'outboundTxId': confirmResult['outboundTxId'],
        });
      } else {
        setState(() {
          _isConfirming = false;
          _statusText = 'Confirmation failed: ${confirmResult['error'] ?? 'Unknown'}';
        });
      }
    } catch (e) {
      if (mounted) {
        setState(() {
          _isConfirming = false;
          _statusText = 'Error: ${e.toString().replaceAll('Exception: ', '')}';
        });
      }
    }
  }

  void _injectPurchaseSetup() {
    if (_purchaseSetup || _treasuryId == null) return;
    _purchaseSetup = true;

    final js = 'setupPurchase(${widget.amountHbar}, "$_treasuryId", ${widget.pcttAmount});';
    _controller.runJavaScript(js);
  }

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      backgroundColor: const Color(0xFF0a0a1a),
      appBar: AppBar(
        backgroundColor: const Color(0xFF0a0a1a),
        title: Text(
          'Buy ${widget.pcttAmount} PCTT',
          style: GoogleFonts.spaceGrotesk(
            color: Colors.white,
            fontWeight: FontWeight.bold,
          ),
        ),
        leading: IconButton(
          icon: const Icon(Icons.close, color: Colors.white),
          onPressed: () => Navigator.of(context).pop(null),
        ),
      ),
      body: Stack(
        children: [
          if (_controller != null)
            WebViewWidget(controller: _controller),

          // Loading overlay
          if (_isLoading)
            const Center(
              child: CircularProgressIndicator(color: AppTheme.neonCyan),
            ),

          // Confirmation overlay
          if (_isConfirming)
            Container(
              color: const Color(0xFF0a0a1a).withOpacity(0.9),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    const CircularProgressIndicator(color: AppTheme.neonGreen),
                    const SizedBox(height: 24),
                    Text(
                      _statusText,
                      style: GoogleFonts.spaceGrotesk(
                        color: AppTheme.neonGreen,
                        fontSize: 16,
                        fontWeight: FontWeight.w600,
                      ),
                      textAlign: TextAlign.center,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'This may take a few seconds...',
                      style: TextStyle(color: AppTheme.textTertiary, fontSize: 13),
                    ),
                  ],
                ),
              ),
            ),
        ],
      ),
    );
  }
}
