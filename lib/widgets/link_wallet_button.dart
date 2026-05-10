import 'package:flutter/foundation.dart';
import 'package:flutter/material.dart';
import 'package:provider/provider.dart';
import 'package:google_fonts/google_fonts.dart';
import '../viewmodels/auth_viewmodel.dart';
import '../theme/app_theme.dart';
import '../services/api_service.dart';
import '../screens/wallet/wallet_webview_screen.dart';
import 'buy_coins_sheet.dart';

/// Widget pour lier un wallet à un compte existant (FLOW A)
/// Utilisé dans le Dashboard pour permettre aux utilisateurs
/// de lier leur wallet Hedera après une inscription email/password
class LinkWalletButton extends StatefulWidget {
  final VoidCallback? onSuccess;
  final VoidCallback? onError;

  const LinkWalletButton({
    Key? key,
    this.onSuccess,
    this.onError,
  }) : super(key: key);

  @override
  State<LinkWalletButton> createState() => _LinkWalletButtonState();
}

class _LinkWalletButtonState extends State<LinkWalletButton> {
  bool _isConnecting = false;

  Future<void> _handleLinkWallet() async {
    if (kIsWeb) {
      if (!mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        const SnackBar(
          content: Text(
              'Web3 wallet connection is not available on web. Please use the native mobile app.'),
          backgroundColor: AppTheme.errorColor,
          duration: Duration(seconds: 3),
        ),
      );
      return;
    }

    setState(() => _isConnecting = true);

    try {
      // Open WebView wallet connection screen
      final result = await Navigator.of(context).push<bool>(
        MaterialPageRoute(
          builder: (context) => WalletWebViewScreen(
            onWalletConnected: () {
              debugPrint('Wallet connected via WebView');
            },
            onCancelled: () {
              debugPrint('Wallet connection cancelled');
            },
          ),
        ),
      );

      if (!mounted) return;

      setState(() => _isConnecting = false);

      if (result == true) {
        // Wallet was linked — refresh user data
        final authViewModel = context.read<AuthViewModel>();
        await authViewModel.checkAuthStatus();

        if (mounted) {
          ScaffoldMessenger.of(context).showSnackBar(
            const SnackBar(
              content: Text('Wallet linked successfully!'),
              backgroundColor: AppTheme.successColor,
            ),
          );
          widget.onSuccess?.call();
        }
      } else {
        // User cancelled or connection failed
        widget.onError?.call();
      }
    } catch (e) {
      if (!mounted) return;

      setState(() => _isConnecting = false);

      final errStr = e.toString().replaceAll('Exception: ', '');
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text(errStr),
          backgroundColor: AppTheme.errorColor,
          duration: const Duration(seconds: 5),
        ),
      );
      widget.onError?.call();
    }
  }

  @override
  Widget build(BuildContext context) {
    final isWebPlatform = kIsWeb;

    return Consumer<AuthViewModel>(
      builder: (context, authViewModel, _) {
        // If a wallet is already linked, show the profile/disconnect view
        if (authViewModel.user?.walletAddress != null) {
          return _buildConnectedView(authViewModel);
        }

        // Link button with neon styling
        return Container(
          height: 50,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(12),
            gradient: AppTheme.primaryGradient,
            boxShadow: [
              BoxShadow(
                color: AppTheme.neonCyan.withOpacity(0.3),
                blurRadius: 15,
                offset: const Offset(0, 4),
              ),
            ],
          ),
          child: ElevatedButton(
            onPressed: (_isConnecting || authViewModel.isLoading || isWebPlatform)
                ? null
                : _handleLinkWallet,
            style: ElevatedButton.styleFrom(
              backgroundColor: Colors.transparent,
              shadowColor: Colors.transparent,
              shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
            ),
            child: _isConnecting || authViewModel.isLoading
                ? const SizedBox(
                    height: 20,
                    width: 20,
                    child: CircularProgressIndicator(color: Colors.white, strokeWidth: 2),
                  )
                : Row(
                    mainAxisAlignment: MainAxisAlignment.center,
                    children: [
                      const Icon(Icons.account_balance_wallet, color: Colors.black, size: 20),
                      const SizedBox(width: 10),
                      Text(
                        isWebPlatform ? 'WEB3 UNAVAILABLE' : 'CONNECT WALLET',
                        style: GoogleFonts.inter(
                          color: Colors.black,
                          fontWeight: FontWeight.bold,
                          fontSize: 13,
                        ),
                      ),
                    ],
                  ),
          ),
        );
      },
    );
  }

  Widget _buildConnectedView(AuthViewModel authVM) {
    return Container(
      padding: const EdgeInsets.all(16),
      decoration: BoxDecoration(
        color: AppTheme.neonCyan.withOpacity(0.05),
        borderRadius: BorderRadius.circular(16),
        border: Border.all(color: AppTheme.neonCyan.withOpacity(0.2)),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          // Header: WALLET CONNECTED + network badge
          Row(
            children: [
              const Icon(Icons.check_circle, color: AppTheme.neonCyan, size: 20),
              const SizedBox(width: 10),
              Text(
                'WALLET CONNECTED',
                style: GoogleFonts.jetBrainsMono(
                  color: AppTheme.neonCyan,
                  fontSize: 12,
                  fontWeight: FontWeight.bold,
                ),
              ),
              const SizedBox(width: 8),
              Container(
                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 3),
                decoration: BoxDecoration(
                  color: AppTheme.neonPurple.withOpacity(0.15),
                  borderRadius: BorderRadius.circular(6),
                  border: Border.all(color: AppTheme.neonPurple.withOpacity(0.3)),
                ),
                child: Text(
                  'TESTNET',
                  style: GoogleFonts.jetBrainsMono(
                    color: AppTheme.neonPurple,
                    fontSize: 9,
                    fontWeight: FontWeight.bold,
                  ),
                ),
              ),
            ],
          ),
          const SizedBox(height: 12),
          // Wallet address
          Container(
            padding: const EdgeInsets.all(12),
            decoration: BoxDecoration(
              color: Colors.black.withOpacity(0.3),
              borderRadius: BorderRadius.circular(8),
            ),
            child: Row(
              children: [
                const Icon(Icons.wallet, color: AppTheme.textTertiary, size: 16),
                const SizedBox(width: 10),
                Expanded(
                  child: Text(
                    authVM.user?.walletAddress ?? '',
                    style: GoogleFonts.jetBrainsMono(
                      color: AppTheme.textSecondary,
                      fontSize: 11,
                    ),
                    overflow: TextOverflow.ellipsis,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 12),
          // Action buttons row: Buy PCTT + Unlink
          Row(
            children: [
              // Buy PCTT Button
              Expanded(
                child: SizedBox(
                  height: 40,
                  child: ElevatedButton.icon(
                    onPressed: () => _openBuySheet(context),
                    icon: const Icon(Icons.monetization_on, size: 16),
                    label: Text(
                      'BUY PCTT',
                      style: GoogleFonts.inter(fontSize: 12, fontWeight: FontWeight.bold),
                    ),
                    style: ElevatedButton.styleFrom(
                      backgroundColor: AppTheme.neonGreen,
                      foregroundColor: AppTheme.bgPrimary,
                      shape: RoundedRectangleBorder(
                        borderRadius: BorderRadius.circular(10),
                      ),
                    ),
                  ),
                ),
              ),
              const SizedBox(width: 10),
              // Unlink button
              SizedBox(
                height: 40,
                child: TextButton.icon(
                  onPressed: authVM.isLoading ? null : () => _confirmUnlink(authVM),
                  icon: authVM.isLoading
                      ? const SizedBox(width: 14, height: 14, child: CircularProgressIndicator(strokeWidth: 2))
                      : const Icon(Icons.link_off, size: 14),
                  label: Text('UNLINK', style: GoogleFonts.inter(fontSize: 11, fontWeight: FontWeight.bold)),
                  style: TextButton.styleFrom(
                    foregroundColor: AppTheme.neonMagenta,
                  ),
                ),
              ),
            ],
          ),
        ],
      ),
    );
  }

  Future<void> _openBuySheet(BuildContext context) async {
    try {
      final balance = await ApiService().getMyPctBalance();
      if (!context.mounted) return;
      BuyCoinsSheet.show(
        context,
        currentBalance: balance,
        onPurchaseComplete: (amount) {
          // Trigger dashboard refresh if parent provided callback
          widget.onSuccess?.call();
        },
      );
    } catch (e) {
      if (!context.mounted) return;
      ScaffoldMessenger.of(context).showSnackBar(
        SnackBar(
          content: Text('Unable to load PCTT balance: $e'),
          backgroundColor: AppTheme.errorColor,
        ),
      );
    }
  }

  Future<void> _confirmUnlink(AuthViewModel authVM) async {
    final confirm = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        backgroundColor: AppTheme.cardSurface,
        title: Text('Unlink Wallet', style: GoogleFonts.spaceGrotesk(color: AppTheme.textPrimary)),
        content: Text('Are you sure you want to disconnect this wallet?', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: Text('Cancel', style: GoogleFonts.inter(color: AppTheme.textSecondary)),
          ),
          TextButton(
            onPressed: () => Navigator.pop(context, true),
            child: Text('Unlink', style: GoogleFonts.inter(color: AppTheme.neonMagenta, fontWeight: FontWeight.bold)),
          ),
        ],
      ),
    );

    if (confirm == true && mounted) {
      await authVM.unlinkWallet();
      if (mounted && authVM.error == null) {
        ScaffoldMessenger.of(context).showSnackBar(
          const SnackBar(content: Text('Wallet unlinked successfully'), backgroundColor: AppTheme.neonCyan),
        );
      }
    }
  }
}
