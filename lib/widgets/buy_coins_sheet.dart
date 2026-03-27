/// Buy Coins Modal — Bottom Sheet
/// Allows user to purchase PCT tokens with HBAR via wallet approval
/// Mirrors web's BuyCoinsModal exactly:
///   1. Fetch treasury account from backend
///   2. Build HBAR transfer transaction
///   3. User approves in HashPack/wallet via WalletConnect
///   4. On success, backend credits PCT (1 HBAR = 100 PCT)

import 'package:flutter/material.dart';
import 'package:google_fonts/google_fonts.dart';
import 'package:provider/provider.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../services/web3_auth_service.dart';
import '../viewmodels/auth_viewmodel.dart';

class BuyCoinsSheet extends StatefulWidget {
  final int currentBalance;
  final VoidCallback? onPurchaseComplete;

  const BuyCoinsSheet({
    Key? key,
    required this.currentBalance,
    this.onPurchaseComplete,
  }) : super(key: key);

  /// Show the bottom sheet
  static Future<void> show(
    BuildContext context, {
    required int currentBalance,
    VoidCallback? onPurchaseComplete,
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
  final _web3 = Web3AuthService();
  final _amountController = TextEditingController(text: '1');
  bool _isLoading = false;
  String? _error;
  Map<String, dynamic>? _result;
  String? _statusMessage;

  static const int _exchangeRate = 100; // 1 HBAR = 100 PCT
  static const List<int> _quickAmounts = [1, 5, 10, 50, 100];

  int get _hbarAmount => int.tryParse(_amountController.text) ?? 0;
  int get _pctPreview => _hbarAmount * _exchangeRate;

  @override
  void dispose() {
    _amountController.dispose();
    super.dispose();
  }

  /// Full purchase flow matching web:
  /// 1. Fetch treasury EVM address
  /// 2. Send HBAR via wallet (user approves in HashPack)
  /// 3. Credit PCT via backend
  Future<void> _purchase() async {
    if (_hbarAmount <= 0) return;

    final authVM = context.read<AuthViewModel>();
    final walletAddress = authVM.user?.walletAddress;

    if (walletAddress == null || walletAddress.isEmpty) {
      setState(() => _error = 'Please link your wallet first from the dashboard');
      return;
    }

    setState(() {
      _isLoading = true;
      _error = null;
      _result = null;
      _statusMessage = 'Fetching treasury account...';
    });

    try {
      // Step 1: Get treasury EVM address from backend
      final treasuryResponse = await _api.getTreasuryInfo();
      final treasuryEvmAddress = treasuryResponse?['treasuryEvmAddress'] as String?;

      if (treasuryEvmAddress == null || treasuryEvmAddress.isEmpty) {
        throw Exception('Treasury account not ready. Please try again later.');
      }

      // Step 2: Send HBAR transfer via wallet (user approves in HashPack)
      setState(() => _statusMessage = 'Approve in HashPack...');

      final txHash = await _web3.sendHbarTransfer(
        treasuryEvmAddress: treasuryEvmAddress,
        amountHbar: _hbarAmount.toDouble(),
      );

      // Step 3: Credit PCT tokens via backend
      setState(() => _statusMessage = 'Crediting PCT tokens...');

      final pctAmount = _hbarAmount * _exchangeRate;
      final creditResponse = await _api.creditCoins(pctAmount);

      if (creditResponse['success'] == true) {
        setState(() {
          _result = {
            ...creditResponse,
            'transactionHash': txHash,
            'pctAmount': pctAmount,
          };
          _isLoading = false;
          _statusMessage = null;
        });
        widget.onPurchaseComplete?.call();
      } else {
        throw Exception(creditResponse['error']?.toString() ?? 'Failed to credit PCT');
      }
    } catch (e) {
      setState(() {
        _error = e.toString().replaceAll('Exception: ', '');
        _isLoading = false;
        _statusMessage = null;
      });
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
                  'Buy PCT Tokens',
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
              'Exchange Rate: 1 HBAR = $_exchangeRate PCT',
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
                  // Wallet status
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
                  // PCT Balance
                  Row(
                    mainAxisAlignment: MainAxisAlignment.spaceBetween,
                    children: [
                      Text(
                        'PCT Balance',
                        style: TextStyle(color: AppTheme.textSecondary, fontSize: 13),
                      ),
                      Text(
                        '${widget.currentBalance} PCT',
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
                          '$_pctPreview PCT',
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

            // Success
            if (_result != null)
              Container(
                padding: const EdgeInsets.all(12),
                margin: const EdgeInsets.only(bottom: 12),
                decoration: BoxDecoration(
                  color: AppTheme.neonGreen.withOpacity(0.08),
                  borderRadius: BorderRadius.circular(12),
                  border: Border.all(color: AppTheme.neonGreen.withOpacity(0.3)),
                ),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Row(
                      children: [
                        Icon(Icons.check_circle, color: AppTheme.neonGreen, size: 18),
                        const SizedBox(width: 8),
                        Text(
                          'Purchase successful!',
                          style: GoogleFonts.spaceGrotesk(
                            color: AppTheme.neonGreen,
                            fontSize: 14,
                            fontWeight: FontWeight.bold,
                          ),
                        ),
                      ],
                    ),
                    const SizedBox(height: 6),
                    Text(
                      '${_result!['pctAmount']} PCT tokens added to your account',
                      style: TextStyle(color: AppTheme.neonGreen.withOpacity(0.8), fontSize: 12),
                    ),
                    if (_result!['transactionHash'] != null) ...[
                      const SizedBox(height: 4),
                      Text(
                        'Tx: ${_shortenAddress(_result!['transactionHash'])}',
                        style: GoogleFonts.jetBrainsMono(
                          color: AppTheme.textTertiary,
                          fontSize: 10,
                        ),
                      ),
                    ],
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
                child: _isLoading
                    ? Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          const SizedBox(
                            width: 18,
                            height: 18,
                            child: CircularProgressIndicator(
                              strokeWidth: 2,
                              color: AppTheme.bgPrimary,
                            ),
                          ),
                          const SizedBox(width: 10),
                          Text(
                            _statusMessage ?? 'Processing...',
                            style: GoogleFonts.spaceGrotesk(
                              fontSize: 14,
                              fontWeight: FontWeight.bold,
                            ),
                          ),
                        ],
                      )
                    : !walletLinked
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
                            _result != null ? 'Purchase More' : 'Buy ${_pctPreview > 0 ? "$_pctPreview PCT" : "Tokens"}',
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
                'Transaction requires wallet approval. Irreversible on Hedera testnet.',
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
    );
  }

  String _shortenAddress(String address) {
    if (address.length <= 12) return address;
    return '${address.substring(0, 6)}...${address.substring(address.length - 4)}';
  }
}
